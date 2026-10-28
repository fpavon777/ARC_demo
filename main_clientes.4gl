-- =============================================================================
#+ Entry point of the customers maintenance as an application of its own.
#+
#+ Same modules as main.4gl, started straight on the customers list. arc-codegen
#+ takes it (main_<app>.4gl + <app>.per) as the unit that gets an Arc contract.
#+ Do not add %"key" strings to this module: it is loaded before the language is set.
-- =============================================================================

IMPORT FGL lib_idioma
IMPORT FGL app_demo

MAIN

  CALL lib_idioma.iniciar()
  CALL app_demo.run_clientes()

END MAIN
