-- =============================================================================
#+ Entry point of the demo: start window (form portada) and ring menu.
#+
#+ It is also the arc-codegen unit of the home screen (main_<app>.4gl + <app>.per).
#+
#+ Sets the application language before anything localizable is loaded: the
#+ runtime only translates modules and forms loaded after reloadResources().
#+ app_demo is an imported module, so it is loaded on demand when run() is
#+ called, that is, after the language has been set. Do not add %"key" strings
#+ to this module: it is already loaded when the language changes.
-- =============================================================================

IMPORT FGL lib_idioma
IMPORT FGL app_demo

MAIN

  CLOSE WINDOW screen
  CALL lib_idioma.iniciar()
  CALL app_demo.run()

END MAIN
