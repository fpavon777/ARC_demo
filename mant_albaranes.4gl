-- =============================================================================
#+ Maintenance of the albaranes (table albaranes of the PostgreSQL database).
#+
#+ A list window (w2, form albaranes) with the actions to create, modify and
#+ delete an albarán and to edit its observations. Creating and modifying open
#+ the albarán record (w6, form albaran); the observations use the modal window
#+ w3. The number of an albarán is a SERIAL: the database gives it when the
#+ albarán is saved. A new albarán is always in state A (alta). Only an albarán
#+ in state A can be deleted and only one in state A or B (bloqueado) can be
#+ modified; one in state F (facturado) or N (anulado) can only be consulted.
#+ The list switches the actions on and off according to the state of the
#+ current row. The record shows the invoicing date or the cancellation date
#+ only when the albarán has one.
#+ The program must have a database connection open (see app_demo.4gl).
-- =============================================================================

IMPORT FGL lib_ui
IMPORT FGL mant_clientes

-- Row of the list; the names are the fields of the screen record s_albaranes
TYPE t_fila RECORD
    a_numero   INTEGER,
    a_estado   STRING,
    a_cliente  INTEGER,
    a_nombre   STRING,
    a_fecha    DATE,
    a_importe  DECIMAL(12,2),
    a_obs      STRING
END RECORD

-- Albarán record; the names are the fields of the form albaran
TYPE t_albaran RECORD
    numero   INTEGER,
    estado   STRING,
    cliente  INTEGER,
    nombre   STRING,
    fecha    DATE,
    importe  DECIMAL(12,2),
    ffacturacion  DATE,
    fanulacion    DATE
END RECORD

-- =============================================================================
#+ Runs the albaranes window until the user leaves it.
-- =============================================================================

PUBLIC FUNCTION mantener() RETURNS ()

  DEFINE l_fila DYNAMIC ARRAY OF t_fila
  DEFINE l_num INTEGER
  DEFINE l_row INTEGER

  OPEN WINDOW w2 WITH FORM "albaranes" ATTRIBUTE(text=%"win.albaranes")
  MESSAGE %"msg.salir"
  CALL cargar(l_fila)
  DISPLAY ARRAY l_fila TO s_albaranes.* ATTRIBUTES(UNBUFFERED, ACCEPT=FALSE, DOUBLECLICK=abrir)

    BEFORE ROW
      CALL acciones(DIALOG, l_fila, DIALOG.getCurrentRow("s_albaranes"))

    ON ACTION alta ATTRIBUTES(TEXT=%"accion.alta", IMAGE="new")
      LET l_num = editar(NULL)
      IF l_num IS NOT NULL THEN
        CALL cargar(l_fila)
        CALL situar(DIALOG, l_fila, buscar(l_fila, l_num))
      END IF

    ON ACTION modificar ATTRIBUTES(ROWBOUND, TEXT=%"accion.modificar", IMAGE="edit", DEFAULTVIEW=YES)
      LET l_row = DIALOG.getCurrentRow("s_albaranes")
      LET l_num = editar(l_fila[l_row].a_numero)
      IF l_num IS NOT NULL THEN
        CALL cargar(l_fila)
        CALL situar(DIALOG, l_fila, buscar(l_fila, l_num))
      END IF

    ON ACTION baja ATTRIBUTES(ROWBOUND, TEXT=%"accion.baja", IMAGE="delete")
      LET l_row = DIALOG.getCurrentRow("s_albaranes")
      IF lib_ui.confirmar(%"conf.baja.titulo", SFMT(%"conf.baja.albaran", l_fila[l_row].a_numero)) THEN
        IF borrar(l_fila[l_row].a_numero) THEN
          CALL cargar(l_fila)
          IF l_row > l_fila.getLength() THEN
            LET l_row = l_fila.getLength()
          END IF
          CALL situar(DIALOG, l_fila, l_row)
        END IF
      END IF

    ON ACTION observaciones ATTRIBUTES(ROWBOUND, TEXT=%"accion.observaciones", IMAGE="check")
      LET l_row = DIALOG.getCurrentRow("s_albaranes")
      LET l_num = l_fila[l_row].a_numero
      CALL observaciones(l_num)
      CALL cargar(l_fila)
      CALL situar(DIALOG, l_fila, buscar(l_fila, l_num))

    ON ACTION consultar ATTRIBUTES(ROWBOUND, TEXT=%"accion.consultar", IMAGE="zoom")
      LET l_row = DIALOG.getCurrentRow("s_albaranes")
      CALL consultar(l_fila[l_row].a_numero)

    -- double click: modify when the state allows it, else consult
    ON ACTION abrir ATTRIBUTES(ROWBOUND, DEFAULTVIEW=NO)
      LET l_row = DIALOG.getCurrentRow("s_albaranes")
      LET l_num = l_fila[l_row].a_numero
      IF l_fila[l_row].a_estado = "A" OR l_fila[l_row].a_estado = "B" THEN
        LET l_num = editar(l_num)
        IF l_num IS NOT NULL THEN
          CALL cargar(l_fila)
          CALL situar(DIALOG, l_fila, buscar(l_fila, l_num))
        END IF
      ELSE
        CALL consultar(l_num)
      END IF

    ON ACTION cancel ATTRIBUTES(ACCELERATOR="f9")
      EXIT DISPLAY

    ON ACTION close
      EXIT DISPLAY

  END DISPLAY
  CLOSE WINDOW w2

END FUNCTION

-- Switches Modify, Consult and Delete on (shown) or off (hidden) according to the state of a row of the list:
-- Modify is offered in state A (alta) and B (bloqueado), Delete only in A, Consult in F (facturado)
-- and N (anulado). No row, no actions.
PRIVATE FUNCTION acciones(d ui.Dialog, p_fila DYNAMIC ARRAY OF t_fila, p_row INTEGER) RETURNS ()

  DEFINE l_modificar, l_baja, l_consultar BOOLEAN

  LET l_modificar = FALSE
  LET l_baja = FALSE
  LET l_consultar = FALSE
  IF p_row >= 1 AND p_row <= p_fila.getLength() THEN
    IF p_fila[p_row].a_estado = "A" OR p_fila[p_row].a_estado = "B" THEN
      LET l_modificar = TRUE
    END IF
    IF p_fila[p_row].a_estado = "A" THEN
      LET l_baja = TRUE
    END IF
    IF p_fila[p_row].a_estado = "F" OR p_fila[p_row].a_estado = "N" THEN
      LET l_consultar = TRUE
    END IF
  END IF
  CALL d.setActionActive("consultar", l_consultar)
  CALL d.setActionActive("modificar", l_modificar)
  CALL d.setActionActive("baja", l_baja)
  -- an action that is not available is not shown at all
  CALL d.setActionHidden("consultar", NOT l_consultar)
  CALL d.setActionHidden("modificar", NOT l_modificar)
  CALL d.setActionHidden("baja", NOT l_baja)

END FUNCTION

-- Puts the cursor on a row (if there is one) and refreshes the actions: the cursor does not
-- always move, for instance when the state of the current row has just changed.
PRIVATE FUNCTION situar(d ui.Dialog, p_fila DYNAMIC ARRAY OF t_fila, p_row INTEGER) RETURNS ()

  IF p_row >= 1 AND p_row <= p_fila.getLength() THEN
    CALL d.setCurrentRow("s_albaranes", p_row)
  END IF
  CALL acciones(d, p_fila, p_row)

END FUNCTION

-- Loads every albarán with the name of its customer into the array. A database error is shown
-- and leaves the array empty.
PRIVATE FUNCTION cargar(p_fila DYNAMIC ARRAY OF t_fila) RETURNS ()

  DEFINE l_fila t_fila

  CALL p_fila.clear()
  TRY
    DECLARE c_albaranes CURSOR FOR
      SELECT albaranes.numero, albaranes.estado, albaranes.cliente,
             clientes.nombre, albaranes.fecha, albaranes.importe,
             CASE WHEN albaranes.observaciones IS NULL THEN 'N' ELSE 'S' END
        FROM albaranes INNER JOIN clientes ON clientes.codigo = albaranes.cliente
       ORDER BY albaranes.numero
    FOREACH c_albaranes INTO l_fila.*
      -- not INTO p_fila[n + 1].*: the failed last fetch would leave an empty row at the end
      CALL p_fila.appendElement()
      LET p_fila[p_fila.getLength()].* = l_fila.*
    END FOREACH
    FREE c_albaranes
  CATCH
    CALL p_fila.clear()
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
  END TRY

END FUNCTION

-- Row of the array holding an albarán, 1 if there is none.
PRIVATE FUNCTION buscar(p_fila DYNAMIC ARRAY OF t_fila, p_numero INTEGER) RETURNS INTEGER

  DEFINE i INTEGER

  FOR i = 1 TO p_fila.getLength()
    IF p_fila[i].a_numero = p_numero THEN
      RETURN i
    END IF
  END FOR
  RETURN 1

END FUNCTION

-- Name of a customer, NULL if the code does not exist (or the database cannot be read).
PRIVATE FUNCTION nombre_cliente(p_codigo INTEGER) RETURNS STRING

  DEFINE l_nombre STRING

  INITIALIZE l_nombre TO NULL
  TRY
    SELECT clientes.nombre INTO l_nombre FROM clientes WHERE clientes.codigo = $p_codigo
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN NULL
  END TRY
  IF sqlca.sqlcode = NOTFOUND THEN
    RETURN NULL
  END IF
  RETURN l_nombre

END FUNCTION

-- Reads an albarán. Returns FALSE (after showing the error) if it cannot be read.
PRIVATE FUNCTION leer(p_numero INTEGER) RETURNS (BOOLEAN, t_albaran)

  DEFINE l_alb t_albaran

  INITIALIZE l_alb TO NULL
  TRY
    SELECT albaranes.numero, albaranes.estado, albaranes.cliente,
           clientes.nombre, albaranes.fecha, albaranes.importe, albaranes.ffacturacion,
           albaranes.fanulacion
      INTO l_alb.*
      FROM albaranes INNER JOIN clientes ON clientes.codigo = albaranes.cliente
     WHERE albaranes.numero = $p_numero
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE, l_alb.*
  END TRY
  IF sqlca.sqlcode = NOTFOUND THEN
    ERROR SFMT(%"error.albaran.noexiste", p_numero)
    RETURN FALSE, l_alb.*
  END IF
  RETURN TRUE, l_alb.*

END FUNCTION

-- A new albarán has no number yet (a SERIAL given when it is saved) and is always in state A, which
-- is not asked: those fields and their labels are hidden. The labels are form fields of their own
-- (lnumero, lestado), like those of the dates below, so they can be hidden.
PRIVATE FUNCTION ocultar_estado(p_nuevo BOOLEAN) RETURNS ()

  DEFINE l_form ui.Form

  LET l_form = ui.Window.getCurrent().getForm()
  CALL l_form.setFieldHidden("numero", p_nuevo)
  CALL l_form.setFieldHidden("lnumero", p_nuevo)
  CALL l_form.setFieldHidden("estado", p_nuevo)
  CALL l_form.setFieldHidden("lestado", p_nuevo)
  IF NOT p_nuevo THEN
    DISPLAY %"albaran.numero" TO lnumero
    DISPLAY %"albaran.estado" TO lestado
  END IF

END FUNCTION

-- Shows the invoicing date and the cancellation date of the open record form only if the albarán
-- has them.
PRIVATE FUNCTION ocultar_fechas(p_alb t_albaran) RETURNS ()

  DEFINE l_form ui.Form
  DEFINE l_sin_fact, l_sin_anul BOOLEAN

  LET l_form = ui.Window.getCurrent().getForm()
  LET l_sin_fact = (p_alb.ffacturacion IS NULL)
  LET l_sin_anul = (p_alb.fanulacion IS NULL)
  CALL l_form.setFieldHidden("ffacturacion", l_sin_fact)
  CALL l_form.setFieldHidden("fanulacion", l_sin_anul)
  -- the labels of both dates are form fields of their own (lfacturacion, lanulacion): a label that is
  -- not bound to a field has no name, so the program could not hide it; their text is displayed
  CALL l_form.setFieldHidden("lfacturacion", l_sin_fact)
  CALL l_form.setFieldHidden("lanulacion", l_sin_anul)
  IF NOT l_sin_fact THEN
    DISPLAY %"albaran.ffacturacion" TO lfacturacion
  END IF
  IF NOT l_sin_anul THEN
    DISPLAY %"albaran.fanulacion" TO lanulacion
  END IF

END FUNCTION

-- Shows an albarán that cannot be modified (invoiced or cancelled), without editing.
PRIVATE FUNCTION consultar(p_numero INTEGER) RETURNS ()

  DEFINE l_alb t_albaran
  DEFINE l_ok BOOLEAN

  CALL leer(p_numero) RETURNING l_ok, l_alb.*
  IF NOT l_ok THEN
    RETURN
  END IF
  OPEN WINDOW w6 WITH FORM "albaran" ATTRIBUTE(text=%"win.albaran.consulta")
  CALL ocultar_fechas(l_alb.*)
  CALL ocultar_estado(FALSE)
  DISPLAY BY NAME l_alb.*
  MENU %"win.albaran.consulta"
    ON ACTION cancel ATTRIBUTES(TEXT=%"action.close", ACCELERATOR="f9")
      EXIT MENU
    ON ACTION close
      EXIT MENU
  END MENU
  CLOSE WINDOW w6

END FUNCTION

-- Opens the albarán record to create (p_numero NULL) or modify an albarán and saves it.
-- Returns the number of the saved albarán (given by the database when it is new), NULL if the
-- user cancelled or it could not be saved.
PRIVATE FUNCTION editar(p_numero INTEGER) RETURNS INTEGER

  DEFINE l_alb t_albaran
  DEFINE l_nuevo, l_ok BOOLEAN
  DEFINE l_nombre STRING
  DEFINE l_num, l_sel INTEGER

  LET l_nuevo = (p_numero IS NULL)
  INITIALIZE l_alb TO NULL
  IF NOT l_nuevo THEN
    CALL leer(p_numero) RETURNING l_ok, l_alb.*
    IF NOT l_ok THEN
      RETURN NULL
    END IF
    IF l_alb.estado != "A" AND l_alb.estado != "B" THEN
      ERROR SFMT(%"error.albaran.estado", p_numero)
      RETURN NULL
    END IF
  END IF

  OPEN WINDOW w6 WITH FORM "albaran" ATTRIBUTE(text=%"win.albaran")
  MESSAGE %"msg.salir"
  CALL ocultar_fechas(l_alb.*)
  CALL ocultar_estado(l_nuevo)
  LET int_flag = FALSE
  INPUT BY NAME l_alb.* ATTRIBUTES(UNBUFFERED, WITHOUT DEFAULTS = NOT l_nuevo)

    BEFORE INPUT
      IF l_nuevo THEN
        -- a new albarán is always in state A: the state is not asked, so it is not shown
        LET l_alb.estado = "A"
        LET l_alb.fecha = TODAY
        LET l_alb.importe = 0
      END IF

    ON ACTION zoom
      LET l_sel = mant_clientes.seleccionar(l_alb.cliente)
      IF l_sel IS NOT NULL THEN
        LET l_alb.cliente = l_sel
        LET l_alb.nombre = nombre_cliente(l_sel)
      END IF

    AFTER FIELD cliente
      IF l_alb.cliente IS NOT NULL THEN
        LET l_nombre = nombre_cliente(l_alb.cliente)
        IF l_nombre IS NULL THEN
          LET l_alb.nombre = NULL
          ERROR SFMT(%"error.cliente.noexiste", l_alb.cliente)
          NEXT FIELD cliente
        END IF
        LET l_alb.nombre = l_nombre
      END IF

    AFTER FIELD importe
      IF l_alb.importe IS NOT NULL AND l_alb.importe < 0 THEN
        ERROR %"error.importe"
        NEXT FIELD importe
      END IF

    ON ACTION cancel ATTRIBUTES(ACCELERATOR="f9")
      LET int_flag = TRUE
      EXIT INPUT

  END INPUT
  CLOSE WINDOW w6
  IF int_flag THEN
    LET int_flag = FALSE
    RETURN NULL
  END IF
  -- the invoicing / cancellation date is the day the albarán gets that state
  IF l_alb.estado = "F" THEN
    IF l_alb.ffacturacion IS NULL THEN
      LET l_alb.ffacturacion = TODAY
    END IF
  ELSE
    LET l_alb.ffacturacion = NULL
  END IF
  IF l_alb.estado = "N" THEN
    IF l_alb.fanulacion IS NULL THEN
      LET l_alb.fanulacion = TODAY
    END IF
  ELSE
    LET l_alb.fanulacion = NULL
  END IF
  CALL guardar(l_nuevo, l_alb.*) RETURNING l_ok, l_num
  IF NOT l_ok THEN
    RETURN NULL
  END IF
  MESSAGE SFMT(%"msg.albaran.guardado", l_num)
  RETURN l_num

END FUNCTION

-- Inserts or updates an albarán. Returns TRUE and its number (the SERIAL the database has just
-- given, for a new one), or FALSE (after showing the error) if it fails. An update only touches an
-- albarán that is still in state A or B: somebody else may have changed it since it was read.
PRIVATE FUNCTION guardar(p_nuevo BOOLEAN, p_alb t_albaran) RETURNS (BOOLEAN, INTEGER)

  DEFINE l_num INTEGER

  LET l_num = p_alb.numero
  TRY
    IF p_nuevo THEN
      INSERT INTO albaranes (estado, cliente, fecha, importe, ffacturacion, fanulacion)
        VALUES ($p_alb.estado, $p_alb.cliente, $p_alb.fecha, $p_alb.importe,
                $p_alb.ffacturacion, $p_alb.fanulacion)
      LET l_num = sqlca.sqlerrd[2]
    ELSE
      UPDATE albaranes
         SET estado = $p_alb.estado, cliente = $p_alb.cliente,
             fecha = $p_alb.fecha, importe = $p_alb.importe,
             ffacturacion = $p_alb.ffacturacion, fanulacion = $p_alb.fanulacion
       WHERE albaranes.numero = $p_alb.numero AND albaranes.estado IN ('A', 'B')
      IF sqlca.sqlerrd[3] = 0 THEN
        ERROR SFMT(%"error.albaran.estado", p_alb.numero)
        RETURN FALSE, NULL
      END IF
    END IF
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE, NULL
  END TRY
  RETURN TRUE, l_num

END FUNCTION

-- Deletes an albarán, only if it is still in state A. Returns TRUE if it was deleted.
PRIVATE FUNCTION borrar(p_numero INTEGER) RETURNS BOOLEAN

  TRY
    DELETE FROM albaranes WHERE albaranes.numero = $p_numero AND albaranes.estado = 'A'
    IF sqlca.sqlerrd[3] = 0 THEN
      ERROR SFMT(%"error.albaran.estado", p_numero)
      RETURN FALSE
    END IF
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE
  END TRY
  MESSAGE %"msg.borrado"
  RETURN TRUE

END FUNCTION

-- Edits the observations of an albarán and saves them.
PRIVATE FUNCTION observaciones(p_numero INTEGER) RETURNS ()

  DEFINE l_texto STRING
  DEFINE l_ok BOOLEAN

  TRY
    SELECT albaranes.observaciones INTO l_texto FROM albaranes WHERE albaranes.numero = $p_numero
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN
  END TRY
  CALL lib_ui.editar_observaciones(SFMT(%"desc.albaran", p_numero), l_texto) RETURNING l_ok, l_texto
  IF NOT l_ok THEN
    RETURN
  END IF
  TRY
    UPDATE albaranes SET observaciones = $l_texto WHERE albaranes.numero = $p_numero
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN
  END TRY
  MESSAGE %"msg.guardado"

END FUNCTION
