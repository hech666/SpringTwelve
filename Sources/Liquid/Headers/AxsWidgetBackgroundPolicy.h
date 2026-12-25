#pragma once
#include <math.h>
#include <stdbool.h>

// RemoveWidgetBackground 2.1.1 (i_82, MIT). Count only large rectangles
// inside one eligible RBLayer display. Small shapes do not advance the count.
typedef struct {
    unsigned major;
    unsigned largeCount;
} AxsWidgetDrawing;

static inline bool AxsWidgetShouldClearRect(AxsWidgetDrawing *drawing,
                                            double width, double height) {
    if (!drawing || drawing->major < 15 || !isfinite(width) || !isfinite(height) ||
        width <= 150.0 || height <= 150.0) return false;
    if (drawing->largeCount < 4) ++drawing->largeCount;
    if (drawing->major == 15) return true;
    if (drawing->major == 16) return drawing->largeCount >= 2;
    return drawing->largeCount == 2 || drawing->largeCount >= 4;
}
