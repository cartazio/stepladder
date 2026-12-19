#include <stddef.h>
#include <dlfcn.h>
#include <string.h>

/* Coz 0.2.5 counter ABI, as declared in its include/coz.h.
 * Diagnostic driver only; an ordinary run without libcoz is a no-op.
 * Called sequentially at phase boundaries, never from parser inner loops. */
typedef struct {
    size_t count;
    size_t backoff;
} coz_counter;

void stepladder_coz_mark(int kind, const char *name)
{
    typedef coz_counter *(*get_counter_fn)(int, const char *);
    static int initialized;
    static get_counter_fn get_counter;
    if (!initialized) {
        void *get = dlsym(RTLD_DEFAULT, "_coz_get_counter");
        _Static_assert(sizeof get_counter == sizeof get, "function pointer size");
        memcpy(&get_counter, &get, sizeof get_counter);
        initialized = 1;
    }
    if (get_counter) {
        coz_counter *counter = get_counter(kind, name);
        if (counter) {
            __atomic_add_fetch(&counter->count, 1, __ATOMIC_RELAXED);
            /* Linux sampling handler applies delay debt; do not apply twice. */
        }
    }
}
