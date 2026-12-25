#include "../Sources/Liquid/Headers/AxsWidgetBackgroundPolicy.h"
#include <assert.h>
#include <stddef.h>

static void checkOrder(unsigned major, const char *pattern) {
    AxsWidgetDrawing pass = {major, 0};
    for (const char *step = pattern; *step; ++step) {
        assert(!AxsWidgetShouldClearRect(&pass, 150, 400));
        assert(!AxsWidgetShouldClearRect(&pass, 400, 150));
        assert(!AxsWidgetShouldClearRect(&pass, 149.9, 151));
        assert(!AxsWidgetShouldClearRect(&pass, NAN, 400));
        assert(!AxsWidgetShouldClearRect(&pass, 400, INFINITY));
        assert(AxsWidgetShouldClearRect(&pass, 150.1, 151) == (*step == '1'));
    }
}

int main(void) {
    assert(!AxsWidgetShouldClearRect(NULL, 300, 300));
    checkOrder(14, "000000");
    checkOrder(15, "111111");
    checkOrder(16, "011111");
    checkOrder(17, "010111");
    checkOrder(18, "010111");
    AxsWidgetDrawing outer = {16, 0}, inner = {16, 0};
    assert(!AxsWidgetShouldClearRect(&outer, 200, 200));
    assert(!AxsWidgetShouldClearRect(&inner, 200, 200));
    assert(AxsWidgetShouldClearRect(&outer, 200, 200));
    return 0;
}
