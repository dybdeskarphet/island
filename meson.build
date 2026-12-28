project('island', ['vala', 'c'], version: '0.1.0', meson_version: '>= 1.5')

add_project_arguments('--fatal-warnings', language: 'vala')

gnome = import('gnome')
maths = meson.get_compiler('c').find_library('m', required: false)

# Used by the parts that have no user interface, which the tests build on their own.
core_dependencies = [
  dependency('glib-2.0'),
  dependency('gobject-2.0'),
  dependency('gio-2.0'),
  dependency('gio-unix-2.0'),
  dependency('json-glib-1.0'),
  meson.get_compiler('vala').find_library('posix'),
  maths,
]

# gtk4-layer-shell has to be linked before libwayland-client, which GTK pulls in.
dependencies = [
  dependency('gtk4-layer-shell-0'),
  dependency('gtk4'),
  dependency('astal-wireplumber-0.1'),
  dependency('astal-mpris-0.1'),
  dependency('gtk4-wayland'),
  dependency('wayland-client'),
] + core_dependencies

# The blur protocol, which neither GTK nor gtk4-layer-shell lets a program use for itself.
wayland_scanner = find_program('wayland-scanner')
protocols = dependency('wayland-protocols', version: '>=1.45').get_variable('pkgdatadir')
blur_protocol = protocols / 'staging/ext-background-effect/ext-background-effect-v1.xml'
blur_sources = files('src/background-effect.c') + [
  custom_target(
    input: blur_protocol,
    output: 'ext-background-effect-v1-client-protocol.h',
    command: [wayland_scanner, 'client-header', '@INPUT@', '@OUTPUT@'],
  ),
  custom_target(
    input: blur_protocol,
    output: 'ext-background-effect-v1-protocol.c',
    command: [wayland_scanner, 'private-code', '@INPUT@', '@OUTPUT@'],
  ),
]

resources = gnome.compile_resources(
  'resources',
  'data/resources.gresource.xml',
  source_dir: 'data',
)

executable(
  'island',
  files(
    'src/activity.vala',
    'src/background-effect.vapi',
    'src/alert-rule.vala',
    'src/alerts.vala',
    'src/cli.vala',
    'src/config.vala',
    'src/contents.vala',
    'src/hover.vala',
    'src/glyph.vala',
    'src/icon.vala',
    'src/input-region.vala',
    'src/layout.vala',
    'src/line-buffer.vala',
    'src/panel.vala',
    'src/pill-slider.vala',
    'src/player-filter.vala',
    'src/popups.vala',
    'src/presets.vala',
    'src/tile-grid.vala',
    'src/crossfade.vala',
    'src/island.vala',
    'src/main.vala',
    'src/niri.vala',
    'src/notifications/inbox.vala',
    'src/notifications/cards.vala',
    'src/notifications/notification.vala',
    'src/notifications/server.vala',
    'src/notifications/rules.vala',
    'src/output.vala',
    'src/pill.vala',
    'src/services.vala',
    'src/settings.vala',
    'src/spring.vala',
    'src/modules/calendar.vala',
    'src/modules/clock.vala',
    'src/modules/custom.vala',
    'src/modules/icons.vala',
    'src/modules/list.vala',
    'src/modules/row.vala',
    'src/modules/module.vala',
    'src/modules/factory.vala',
    'src/modules/slider.vala',
    'src/modules/title.vala',
    'src/modules/tile.vala',
    'src/providers/audio.vala',
    'src/providers/battery.vala',
    'src/providers/bluetooth.vala',
    'src/providers/bluez.vala',
    'src/providers/cpu.vala',
    'src/providers/day.vala',
    'src/providers/disk.vala',
    'src/providers/gpu.vala',
    'src/providers/iwd.vala',
    'src/providers/iwd-agent.vala',
    'src/providers/level.vala',
    'src/providers/memory.vala',
    'src/providers/sensors.vala',
    'src/providers/processes.vala',
    'src/providers/screen-share.vala',
    'src/providers/mounts.vala',
    'src/providers/poll.vala',
    'src/providers/temperature.vala',
    'src/providers/tray-menu.vala',
    'src/providers/tray.vala',
    'src/tray/item.vala',
    'src/tray/menu.vala',
    'src/tray/tray.vala',
    'src/tray/watcher.vala',
    'src/providers/wifi.vala',
    'src/providers/wired.vala',
    'src/providers/brightness.vala',
    'src/providers/command.vala',
    'src/providers/media.vala',
    'src/providers/mic-use.vala',
    'src/providers/notifications.vala',
    'src/providers/provider.vala',
    'src/providers/dbus-values.vala',
    'src/view/buttons.vala',
    'src/view/card.vala',
    'src/view/clamp.vala',
    'src/view/icon-files.vala',
    'src/view/pictures.vala',
    'src/view/view.vala',
    'src/modules/workspaces.vala',
  ),
  resources,
  blur_sources,
  include_directories: include_directories('src'),
  dependencies: dependencies,
  install: true,
)

# Each test is built from the sources it covers.
tests = {
  'alert-rule': ['alert-rule', 'providers/level', 'output', 'settings'],
  'cli': ['cli'],
  'alerts': ['alerts', 'view/view', 'providers/provider', 'output', 'settings'],
  'command': ['providers/command', 'providers/provider', 'line-buffer', 'output', 'settings'],
  'config': ['config', 'settings'],
  'bluetooth': [
    'providers/bluetooth', 'providers/bluez', 'providers/dbus-values',
    'providers/provider', 'output', 'settings',
  ],
  'icon-files': ['view/icon-files'],
  'wifi': [
    'providers/wifi', 'providers/iwd', 'providers/iwd-agent', 'providers/wired',
    'providers/dbus-values',
    'providers/provider', 'output', 'settings',
  ],
  'stats': [
    'providers/battery', 'providers/cpu', 'providers/level', 'providers/memory',
    'providers/poll', 'providers/provider', 'providers/processes', 'providers/mounts',
    'output', 'settings',
  ],
  'layout': ['layout'],
  'line-buffer': ['line-buffer'],
  'notification-rules': ['notifications/rules', 'settings'],
  'niri': ['niri'],
  'output': ['output', 'settings'],
  'pictures': ['view/pictures'],
  'player-filter': ['player-filter'],
  'presets': ['presets', 'settings'],
  'spring': ['spring'],
  'view': ['view/view', 'output', 'settings'],
}

foreach name, parts : tests
  sources = ['tests/' + name + '-test.vala']
  foreach part : parts
    sources += 'src/' + part + '.vala'
  endforeach
  # Pictures need GDK's textures, though no display.
  test(name, executable(name + '-test', files(sources),
    dependencies: name == 'pictures' ? dependencies : core_dependencies))
endforeach

linter = find_program('io.elementary.vala-lint', required: false)
if linter.found()
  test(
    'lint',
    linter,
    args: ['--config', meson.project_source_root() / 'vala-lint.conf',
           meson.project_source_root() / 'src', meson.project_source_root() / 'tests'],
  )
endif
