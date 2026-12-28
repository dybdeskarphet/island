/* The Wayland side of background-effect.h, in C because Vala has no bindings for this protocol. */
#include "background-effect.h"

#include <gdk/wayland/gdkwayland.h>
#include <math.h>
#include <string.h>

#include "ext-background-effect-v1-client-protocol.h"

struct _IslandBlur {
    struct wl_compositor *compositor;
    struct ext_background_effect_surface_v1 *effect;
};

static void
on_global (void *data, struct wl_registry *registry, uint32_t name, const char *interface,
    uint32_t version)
{
    struct ext_background_effect_manager_v1 **manager = data;

    if (strcmp (interface, ext_background_effect_manager_v1_interface.name) == 0) {
        *manager = wl_registry_bind (registry, name,
            &ext_background_effect_manager_v1_interface, 1);
    }
}

static void
on_global_remove (void *data, struct wl_registry *registry, uint32_t name)
{
}

static const struct wl_registry_listener registry_listener = { on_global, on_global_remove };

/* Looked up once, on a queue of its own so that none of GTK's events are handled early. */
static struct ext_background_effect_manager_v1 *
find_manager (GdkDisplay *display)
{
    static struct ext_background_effect_manager_v1 *manager = NULL;
    static gboolean searched = FALSE;

    if (searched) {
        return manager;
    }
    searched = TRUE;

    struct wl_display *wayland = gdk_wayland_display_get_wl_display (display);
    struct wl_event_queue *queue = wl_display_create_queue (wayland);
    struct wl_display *wrapper = wl_proxy_create_wrapper (wayland);
    wl_proxy_set_queue ((struct wl_proxy *) wrapper, queue);

    struct wl_registry *registry = wl_display_get_registry (wrapper);
    wl_proxy_wrapper_destroy (wrapper);
    wl_registry_add_listener (registry, &registry_listener, &manager);
    wl_display_roundtrip_queue (wayland, queue);

    wl_registry_destroy (registry);
    if (manager != NULL) {
        wl_proxy_set_queue ((struct wl_proxy *) manager, NULL);
    }
    wl_event_queue_destroy (queue);
    return manager;
}

IslandBlur *
island_blur_new (GdkSurface *surface)
{
    GdkDisplay *display = gdk_surface_get_display (surface);

    if (!GDK_IS_WAYLAND_SURFACE (surface)) {
        return NULL;
    }
    struct ext_background_effect_manager_v1 *manager = find_manager (display);
    if (manager == NULL) {
        return NULL;
    }

    IslandBlur *blur = g_new0 (IslandBlur, 1);
    blur->compositor = gdk_wayland_display_get_wl_compositor (display);
    blur->effect = ext_background_effect_manager_v1_get_background_effect (manager,
        gdk_wayland_surface_get_wl_surface (surface));
    return blur;
}

void
island_blur_set (IslandBlur *blur, int x, int y, int width, int height, int radius)
{
    if (width <= 0 || height <= 0) {
        ext_background_effect_surface_v1_set_blur_region (blur->effect, NULL);
        return;
    }
    radius = MIN (radius, MIN (width, height) / 2);

    struct wl_region *region = wl_compositor_create_region (blur->compositor);
    wl_region_add (region, x, y + radius, width, height - 2 * radius);
    /* A region is made of rectangles, so a round corner takes one for each line of pixels. */
    for (int line = 0; line < radius; line++) {
        double from_centre = radius - line - 0.5;
        int inset = ceil (radius - sqrt (radius * radius - from_centre * from_centre));
        wl_region_add (region, x + inset, y + line, width - 2 * inset, 1);
        wl_region_add (region, x + inset, y + height - 1 - line, width - 2 * inset, 1);
    }
    ext_background_effect_surface_v1_set_blur_region (blur->effect, region);
    wl_region_destroy (region);
}

void
island_blur_free (IslandBlur *blur)
{
    ext_background_effect_surface_v1_destroy (blur->effect);
    g_free (blur);
}
