#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <sys/mman.h>
#include <sys/stat.h>
#include <unistd.h>

/* One demand-paged read-only mapping. No MAP_POPULATE or prefault pass. */
int sl_map_file(const char *path, unsigned char **address, size_t *length) {
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return -1;
    struct stat info;
    if (fstat(fd, &info) < 0) {
        int saved = errno;
        close(fd);
        errno = saved;
        return -1;
    }
    if (!S_ISREG(info.st_mode) || info.st_size < 0 ||
        (uintmax_t)info.st_size > (uintmax_t)INTPTR_MAX) {
        close(fd);
        errno = !S_ISREG(info.st_mode) ? EINVAL : EOVERFLOW;
        return -1;
    }
    *length = (size_t)info.st_size;
    if (*length == 0) {
        *address = NULL;
        close(fd);
        return 0;
    }
    void *mapped = mmap(NULL, *length, PROT_READ, MAP_PRIVATE, fd, 0);
    int saved = errno;
    close(fd);
    if (mapped == MAP_FAILED) {
        errno = saved;
        return -1;
    }
    *address = mapped;
    return 0;
}

void sl_unmap_file(unsigned char *address, size_t length) {
    (void)munmap(address, length);
}
