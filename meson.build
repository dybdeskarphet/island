project('island', ['vala', 'c'], version: '0.1.0', meson_version: '>= 1.5')

add_project_arguments('--fatal-warnings', language: 'vala')

gnome = import('gnome')

# gtk4-layer-shell has to be linked before libwayland-client, which GTK pulls in.
dependencies = [
  dependency('gtk4-layer-shell-0'),
  dependency('gtk4'),
  meson.get_compiler('c').find_library('m', required: false),
]

resources = gnome.compile_resources(
  'resources',
  'data/resources.gresource.xml',
  source_dir: 'data',
)

executable(
  'island',
  files(
    'src/main.vala',
    'src/island.vala',
    'src/spring.vala',
    'src/modules/clock.vala',
  ),
  resources,
  dependencies: dependencies,
  install: true,
)

spring_test = executable(
  'spring-test',
  files('src/spring.vala', 'tests/spring-test.vala'),
  dependencies: [
    dependency('glib-2.0'),
    dependency('gobject-2.0'),
    meson.get_compiler('c').find_library('m', required: false),
  ],
)
test('spring', spring_test)

linter = find_program('io.elementary.vala-lint', required: false)
if linter.found()
  test(
    'lint',
    linter,
    args: ['--config', meson.project_source_root() / 'vala-lint.conf',
           meson.project_source_root() / 'src', meson.project_source_root() / 'tests'],
  )
endif
