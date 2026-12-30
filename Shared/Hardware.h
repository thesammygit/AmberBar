#include <stdint.h>
int32_t lightRead(void);
#ifdef AMBER_SERVICE
int32_t lightWrite(int32_t mode);
#else
uint32_t sensorOpen(void);
void sensorClose(uint32_t connection);
double sensorRead(uint32_t connection, const char *key);
#endif
