-- =============================================================================
#+ Demo program body: start window with the main ring menu, and the
#+ maintenance of albaranes and customers (see mant_albaranes.4gl and mant_clientes.4gl).
#+
#+ Loaded from main.4gl once the application language has been set, so every
#+ %"key" literal of this module is resolved in the user's language.
-- =============================================================================

IMPORT FGL mant_albaranes
IMPORT FGL mant_clientes

-- Logical database name: see dbi.database.arc_demo.* in fglprofile and db/schema.sql
PRIVATE CONSTANT C_BD = "arc_demo"

-- =============================================================================
#+ Runs the program: opens the start window and the main ring menu.
-- =============================================================================

PUBLIC FUNCTION run() RETURNS ()

  CALL ui.Interface.loadStyles("demo")
  OPEN WINDOW w1 WITH FORM "portada" ATTRIBUTE(style="main", text=%"app.titulo")
  CALL ui.Window.getCurrent().getForm().setElementText("l2", SFMT(%"portada.fecha", TODAY))
  -- albaranes, customers and the countries combobox are read from the database
  CALL conectar()
  MENU %"menu.titulo"

    ON ACTION albaranes ATTRIBUTES(TEXT=%"menu.albaranes", COMMENT=%"menu.albaranes.comment")
      CALL mant_albaranes.mantener()

    ON ACTION clientes ATTRIBUTES(TEXT=%"menu.clientes", COMMENT=%"menu.clientes.comment")
      CALL mant_clientes.mantener()

    ON ACTION sal ATTRIBUTES(TEXT=%"menu.sal", ACCELERATOR="f9", IMAGE="exit")
      EXIT MENU

  END MENU
  CLOSE WINDOW w1
  CALL desconectar()

END FUNCTION

-- =============================================================================
#+ Runs the albaranes maintenance on its own (entry point main_albaranes.4gl).
-- =============================================================================

PUBLIC FUNCTION run_albaranes() RETURNS ()

  CALL ui.Interface.loadStyles("demo")
  CALL conectar()
  CALL mant_albaranes.mantener()
  CALL desconectar()

END FUNCTION

-- =============================================================================
#+ Runs the customers maintenance on its own (entry point main_clientes.4gl).
-- =============================================================================

PUBLIC FUNCTION run_clientes() RETURNS ()

  CALL ui.Interface.loadStyles("demo")
  CALL conectar()
  CALL mant_clientes.mantener()
  CALL desconectar()

END FUNCTION

PRIVATE FUNCTION conectar() RETURNS ()

  TRY
    CONNECT TO C_BD AS "main"
  CATCH
    ERROR SFMT(%"error.bd", sqlca.sqlcode, SQLERRMESSAGE)
  END TRY

END FUNCTION

PRIVATE FUNCTION desconectar() RETURNS ()

  TRY
    DISCONNECT "main"
  CATCH
    -- no connection was opened
  END TRY

END FUNCTION
