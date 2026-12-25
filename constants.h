#pragma once

// Original MapMaker drawing bounds in radians.
#define PI 3.14159
#define INPUT_LATITUDE_LIMIT 75.0
#define OUTPUT_LATITUDE_LIMIT 80.0
#define ITop (PI * INPUT_LATITUDE_LIMIT / 180.0)
#define IBottom (-ITop)
#define ILeft (-PI)
#define IRight PI
#define OTop (PI * OUTPUT_LATITUDE_LIMIT / 180.0)
#define OBottom (-OTop)
#define OLeft (-PI)
#define ORight PI

#define MAXFRAMES 72
#define FORWARD -1
#define STOPPED 0
#define BACKWARD 1
#define MAXROT 180.0
#define MINROT 5.0
