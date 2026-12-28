/* Asks the compositor to blur what is behind part of a window, through ext-background-effect. */
#pragma once

#include <gdk/gdk.h>

typedef struct _IslandBlur IslandBlur;

/* NULL if the compositor doesn't offer the protocol. */
IslandBlur *island_blur_new (GdkSurface *surface);

/* A rounded rectangle in the window, taken up with its next frame. No size means no blur. */
void island_blur_set (IslandBlur *blur, int x, int y, int width, int height, int radius);

void island_blur_free (IslandBlur *blur);
