project('island', ['vala', 'c'], version: files('VERSION'),
  license: 'GPL-3.0-or-later', meson_version: '>= 1.5')

add_project_arguments('--fatal-warnings', language: 'vala')
if dependency('gtk4').version().version_compare('>=4.20')
  add_project_arguments('--define=GTK_4_20', language: 'vala')
endif

gnome = import('gnome')
maths = meson.get_compiler('c').find_library('m', required: false)

# gtk4-layer-shell has to be linked before libwayland-client, which GTK pulls in.
dependencies = [
  dependency('gtk4-layer-shell-0'),
  dependency('gtk4'),
  dependency('astal-wireplumber-0.1'),
  dependency('astal-mpris-0.1'),
  dependency('gtk4-wayland'),
  dependency('wayland-client'),
  dependency('glib-2.0'),
  dependency('gobject-2.0'),
  dependency('gio-2.0'),
  dependency('gio-unix-2.0'),
  dependency('json-glib-1.0'),
  meson.get_compiler('vala').find_library('posix'),
  maths,
]

# The blur protocol, which neither GTK nor gtk4-layer-shell lets a program use for itself.
# Its description is copied from wayland-protocols 1.45, which not every distribution has yet.
wayland_scanner = find_program('wayland-scanner')
blur_protocol = files('protocols/ext-background-effect-v1.xml')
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

# Files are found rather than listed, so that adding one needs no edit here. A build folder that
# already exists has to be told: "meson setup --reconfigure build".
# Paths stay relative, or files of the same name in different folders would collide.
list = 'cd "$1" && find "$2" -name "$3" ! -name main.vala | LC_ALL=C sort'
root = meson.project_source_root()
sources = run_command('sh', '-c', list, 'sh', root, 'src', '*.vala',
  check: true).stdout().strip().split('\n')
tests = run_command('sh', '-c', list, 'sh', root, 'tests', '*-test.vala',
  check: true).stdout().strip().split('\n')

version = configure_file(
  input: 'src/version.vala.in',
  output: 'version.vala',
  configuration: {'VERSION': meson.project_version()},
)

# Everything but the entry point, which the program and each test link.
core = static_library(
  'island-core',
  files(sources, 'src/background-effect.vapi'),
  version,
  blur_sources,
  include_directories: include_directories('src'),
  dependencies: dependencies,
)

executable(
  'island',
  'src/main.vala',
  resources,
  link_with: core,
  include_directories: include_directories('src'),
  dependencies: dependencies,
  install: true,
)

# For distributions without the Home Manager module, which writes its own.
service = configure_file(
  input: 'data/island.service.in',
  output: 'island.service',
  configuration: {'BINDIR': get_option('prefix') / get_option('bindir')},
)
install_data(service, install_dir: get_option('prefix') / 'lib/systemd/user')
install_subdir('examples', install_dir: get_option('datadir') / 'doc/island')
install_data('LICENSE', install_dir: get_option('datadir') / 'licenses/island')

foreach path : tests
  name = path.split('/')[-1].replace('-test.vala', '')
  test(name, executable(name + '-test', files(path),
    link_with: core,
    include_directories: include_directories('src'),
    dependencies: dependencies))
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
