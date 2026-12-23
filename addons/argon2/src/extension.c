/* Makes the Argon2 reference implementation available to Godot as class "Argon2":
 *
 *   static String hash(String password, String salt, int memory_kib, int passes)
 *       Argon2id with 16+ bytes of salt (taken as UTF-8), one lane, 32 bytes result.
 *       Returns the usual "$argon2id$v=19$..." text, or "" on failure.
 *   static bool verify(String password, String encoded)
 *
 * On Windows also class "UserSecret", for secrets that must be read again (DPAPI, only
 * the same Windows user can decrypt them). Both return "" on failure:
 *
 *   static String protect(String secret)      -> hexadecimal text
 *   static String unprotect(String protected)
 *
 * Uses Godot's C interface directly, so there is nothing to build but this and Argon2.
 */
#include "argon2/argon2.h"
#include "argon2/core.h"
#include "gdextension_interface.h"

#ifdef _WIN32
#include <windows.h>
#include <wincrypt.h>
#endif
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { uint64_t opaque[1]; } String;      /* also StringName: one pointer */

static GDExtensionInterfaceStringToUtf8Chars string_to_utf8;
static GDExtensionInterfaceStringNewWithUtf8Chars string_new;
static GDExtensionInterfaceStringNameNewWithLatin1Chars name_new;
static GDExtensionInterfaceClassdbRegisterExtensionClass6 register_class;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod register_method;
static GDExtensionInterfaceClassdbUnregisterExtensionClass unregister_class;
static GDExtensionTypeFromVariantConstructorFunc string_from_variant, int_from_variant;
static GDExtensionVariantFromTypeConstructorFunc variant_from_string, variant_from_bool;
static GDExtensionPtrDestructor string_free, name_free;
static GDExtensionClassLibraryPtr library;

enum { HASH, VERIFY, PROTECT, UNPROTECT };
static const int ARGUMENTS[] = { 4, 2, 1, 1 };

/* Copy of a Godot string as C string; release with drop(). */
static char *take(GDExtensionConstStringPtr text, size_t *length) {
	*length = (size_t)string_to_utf8(text, NULL, 0);
	char *copy = calloc(*length + 1, 1);
	if (copy) {
		string_to_utf8(text, copy, (GDExtensionInt)*length);
	}
	return copy;
}

static void drop(char *copy, size_t length) {
	if (copy) {
		secure_wipe_memory(copy, length); /* passwords should not linger */
		free(copy);
	}
}

static void make_hash(const GDExtensionConstTypePtr *args, char *out, size_t size) {
	size_t password_length, salt_length;
	char *password = take(args[0], &password_length);
	char *salt = take(args[1], &salt_length);
	int64_t memory = *(const int64_t *)args[2], passes = *(const int64_t *)args[3];
	out[0] = 0;
	if (password && salt && salt_length >= 16 && memory > 0 && memory <= 1 << 20 && passes > 0 && passes <= 100
			&& argon2id_hash_encoded((uint32_t)passes, (uint32_t)memory, 1, password, password_length,
					salt, salt_length, 32, out, size) != ARGON2_OK) {
		out[0] = 0;
	}
	drop(password, password_length);
	drop(salt, salt_length);
}

static GDExtensionBool verify(const GDExtensionConstTypePtr *args) {
	size_t password_length, encoded_length;
	char *password = take(args[0], &password_length);
	char *encoded = take(args[1], &encoded_length);
	GDExtensionBool ok = password && encoded && argon2id_verify(encoded, password, password_length) == ARGON2_OK;
	drop(password, password_length);
	drop(encoded, encoded_length);
	return ok;
}

#ifdef _WIN32
#define MAX_SECRET 1024

static void protect(const GDExtensionConstTypePtr *args, char *out) {
	size_t length;
	char *secret = take(args[0], &length);
	DATA_BLOB in = { (DWORD)length, (BYTE *)secret }, sealed;
	out[0] = 0;
	if (secret && length && length <= MAX_SECRET && CryptProtectData(&in, NULL, NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &sealed)) {
		if (sealed.cbData <= 2 * MAX_SECRET) {
			for (DWORD i = 0; i < sealed.cbData; i++) {
				snprintf(out + 2 * i, 3, "%02x", sealed.pbData[i]);
			}
		}
		LocalFree(sealed.pbData);
	}
	drop(secret, length);
}

static void unprotect(const GDExtensionConstTypePtr *args, char *out) {
	size_t length;
	char *text = take(args[0], &length);
	BYTE bytes[2 * MAX_SECRET];
	DWORD count = 0;
	out[0] = 0;
	unsigned int value;
	while (text && count < sizeof bytes && 2 * count + 1 < length && sscanf(text + 2 * count, "%2x", &value) == 1) {
		bytes[count++] = (BYTE)value;
	}
	DATA_BLOB in = { count, bytes }, plain;
	if (count && 2 * count == length && CryptUnprotectData(&in, NULL, NULL, NULL, NULL, CRYPTPROTECT_UI_FORBIDDEN, &plain)) {
		if (plain.cbData <= MAX_SECRET) {
			memcpy(out, plain.pbData, plain.cbData);
			out[plain.cbData] = 0;
		}
		secure_wipe_memory(plain.pbData, plain.cbData);
		LocalFree(plain.pbData);
	}
	drop(text, length);
}
#else
#define MAX_SECRET 128
#endif

/* Typed call: arguments are the values themselves. */
static void typed_call(void *which, GDExtensionClassInstancePtr self, const GDExtensionConstTypePtr *args, GDExtensionTypePtr result) {
	(void)self;
	if ((intptr_t)which != VERIFY) {
		char text[4 * MAX_SECRET + 1] = "";
		if ((intptr_t)which == HASH) {
			make_hash(args, text, sizeof text);
		}
#ifdef _WIN32
		else if ((intptr_t)which == PROTECT) {
			protect(args, text);
		} else {
			unprotect(args, text);
		}
#endif
		string_free(result);
		string_new(result, text);
		secure_wipe_memory(text, sizeof text);
	} else {
		*(GDExtensionBool *)result = verify(args);
	}
}

/* Untyped call: arguments are Variants. */
static void variant_call(void *which, GDExtensionClassInstancePtr self, const GDExtensionConstVariantPtr *args,
		GDExtensionInt count, GDExtensionVariantPtr result, GDExtensionCallError *error) {
	int expected = ARGUMENTS[(intptr_t)which];
	if (count != expected) {
		error->error = count < expected ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		error->expected = expected;
		return;
	}
	String text[2];
	string_new(&text[0], "");
	string_new(&text[1], "");
	int64_t number[2] = { 0, 0 };
	GDExtensionConstTypePtr plain[4] = { &text[0], &text[1], &number[0], &number[1] };
	for (int i = 0; i < expected; i++) {
		if (i < 2) {
			string_free(&text[i]);
			string_from_variant(&text[i], (GDExtensionVariantPtr)args[i]);
		} else {
			int_from_variant(&number[i - 2], (GDExtensionVariantPtr)args[i]);
		}
	}
	if ((intptr_t)which != VERIFY) {
		String encoded;
		string_new(&encoded, "");
		typed_call(which, self, plain, &encoded);
		variant_from_string(result, &encoded);
		string_free(&encoded);
	} else {
		GDExtensionBool ok = verify(plain);
		variant_from_bool(result, &ok);
	}
	string_free(&text[0]);
	string_free(&text[1]);
	error->error = GDEXTENSION_CALL_OK;
}

static void add_method(const String *class_name, const char *name, intptr_t which, GDExtensionVariantType result) {
	String method_name, empty_name, empty;
	name_new(&method_name, name, 0);
	name_new(&empty_name, "", 0);
	string_new(&empty, "");
	GDExtensionPropertyInfo info[5];
	GDExtensionClassMethodArgumentMetadata metadata[4] = { 0 };
	for (int i = 0; i < 5; i++) {
		info[i] = (GDExtensionPropertyInfo){ i == 4 ? result : i < 2 ? GDEXTENSION_VARIANT_TYPE_STRING : GDEXTENSION_VARIANT_TYPE_INT,
			&empty_name, &empty_name, 0, &empty, 6 /* PROPERTY_USAGE_DEFAULT */ };
	}
	GDExtensionClassMethodInfo method = { 0 };
	method.name = &method_name;
	method.method_userdata = (void *)which;
	method.call_func = variant_call;
	method.ptrcall_func = typed_call;
	method.method_flags = GDEXTENSION_METHOD_FLAG_NORMAL | GDEXTENSION_METHOD_FLAG_STATIC;
	method.has_return_value = 1;
	method.return_value_info = &info[4];
	method.argument_count = (uint32_t)ARGUMENTS[which];
	method.arguments_info = info;
	method.arguments_metadata = metadata;
	register_method(library, class_name, &method);
	name_free(&method_name);
	name_free(&empty_name);
	string_free(&empty);
}

static void free_instance(void *userdata, GDExtensionClassInstancePtr instance) {
	(void)userdata;
	(void)instance; /* abstract class: there are no instances */
}

static void add_class(const char *name, intptr_t first, const char *first_name, intptr_t second, const char *second_name) {
	String class_name, parent;
	name_new(&class_name, name, 0);
	name_new(&parent, "RefCounted", 0);
	GDExtensionClassCreationInfo6 info = { 0 };
	info.is_abstract = 1;
	info.is_exposed = 1;
	info.free_instance_func = free_instance;
	register_class(library, &class_name, &parent, &info);
	add_method(&class_name, first_name, first, GDEXTENSION_VARIANT_TYPE_STRING);
	add_method(&class_name, second_name, second, second == VERIFY ? GDEXTENSION_VARIANT_TYPE_BOOL : GDEXTENSION_VARIANT_TYPE_STRING);
	name_free(&class_name);
	name_free(&parent);
}

static void remove_class(const char *name) {
	String class_name;
	name_new(&class_name, name, 0);
	unregister_class(library, &class_name);
	name_free(&class_name);
}

static void start(void *userdata, GDExtensionInitializationLevel level) {
	(void)userdata;
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
		add_class("Argon2", HASH, "hash", VERIFY, "verify");
#ifdef _WIN32
		add_class("UserSecret", PROTECT, "protect", UNPROTECT, "unprotect");
#endif
	}
}

static void stop(void *userdata, GDExtensionInitializationLevel level) {
	(void)userdata;
	if (level == GDEXTENSION_INITIALIZATION_SCENE) {
#ifdef _WIN32
		remove_class("UserSecret");
#endif
		remove_class("Argon2");
	}
}

#ifdef _WIN32
__declspec(dllexport)
#else
__attribute__((visibility("default")))
#endif
GDExtensionBool argon2_extension_init(GDExtensionInterfaceGetProcAddress get, GDExtensionClassLibraryPtr lib, GDExtensionInitialization *init) {
	library = lib;
	string_to_utf8 = (GDExtensionInterfaceStringToUtf8Chars)get("string_to_utf8_chars");
	string_new = (GDExtensionInterfaceStringNewWithUtf8Chars)get("string_new_with_utf8_chars");
	name_new = (GDExtensionInterfaceStringNameNewWithLatin1Chars)get("string_name_new_with_latin1_chars");
	register_class = (GDExtensionInterfaceClassdbRegisterExtensionClass6)get("classdb_register_extension_class6");
	register_method = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)get("classdb_register_extension_class_method");
	unregister_class = (GDExtensionInterfaceClassdbUnregisterExtensionClass)get("classdb_unregister_extension_class");
	GDExtensionInterfaceGetVariantToTypeConstructor to_type = (GDExtensionInterfaceGetVariantToTypeConstructor)get("get_variant_to_type_constructor");
	GDExtensionInterfaceGetVariantFromTypeConstructor from_type = (GDExtensionInterfaceGetVariantFromTypeConstructor)get("get_variant_from_type_constructor");
	GDExtensionInterfaceVariantGetPtrDestructor destructor = (GDExtensionInterfaceVariantGetPtrDestructor)get("variant_get_ptr_destructor");
	if (!string_to_utf8 || !string_new || !name_new || !register_class || !register_method || !unregister_class
			|| !to_type || !from_type || !destructor) {
		return 0;
	}
	string_from_variant = to_type(GDEXTENSION_VARIANT_TYPE_STRING);
	int_from_variant = to_type(GDEXTENSION_VARIANT_TYPE_INT);
	variant_from_string = from_type(GDEXTENSION_VARIANT_TYPE_STRING);
	variant_from_bool = from_type(GDEXTENSION_VARIANT_TYPE_BOOL);
	string_free = destructor(GDEXTENSION_VARIANT_TYPE_STRING);
	name_free = destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	init->initialize = start;
	init->deinitialize = stop;
	return 1;
}
