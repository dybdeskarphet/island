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
  maths,
]

# gtk4-layer-shell has to be linked before libwayland-client, which GTK pulls in.
dependencies = [dependency('gtk4-layer-shell-0'), dependency('gtk4')] + core_dependencies

resources = gnome.compile_resources(
  'resources',
  'data/resources.gresource.xml',
  source_dir: 'data',
)

executable(
  'island',
  files(
    'src/auto-hide.vala',
    'src/config.vala',
    'src/island.vala',
    'src/main.vala',
    'src/niri.vala',
    'src/pill.vala',
    'src/spring.vala',
    'src/modules/clock.vala',
    'src/modules/module.vala',
    'src/modules/title.vala',
    'src/modules/workspaces.vala',
  ),
  resources,
  dependencies: dependencies,
  install: true,
)

foreach name : ['config', 'niri', 'spring']
  test(
    name,
    executable(
      name + '-test',
      files('src/' + name + '.vala', 'tests/' + name + '-test.vala'),
      dependencies: core_dependencies,
    ),
  )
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
