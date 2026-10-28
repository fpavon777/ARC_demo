-- =============================================================================
#+ Maintenance of the customers (table clientes of the PostgreSQL database).
#+
#+ A list window (w5, form clientes) with the actions to create, modify and
#+ delete a customer and to edit its observations. Creating and modifying open
#+ the customer record (w4, form cliente); the observations use the modal
#+ window w3. A customer that has albaranes cannot be deleted: the list shows how many it has
#+ and switches Delete off for them. seleccionar() lets another module pick a customer (w7). The code of a customer is a SERIAL: the database gives it when
#+ the customer is saved. The list marks the customers that have observations.
#+ The program must have a database connection open (see app_demo.4gl).
-- =============================================================================

IMPORT FGL lib_ui

-- Row of the list; the names are the fields of the screen record s_clientes
TYPE t_fila RECORD
    c_codigo     INTEGER,
    c_nombre     STRING,
    c_ciudad     STRING,
    c_provincia  STRING,
    c_telefono   STRING,
    c_albaranes  INTEGER,
    c_obs        STRING
END RECORD

-- Row of the list of the customer selector; the names are the fields of the screen record s_selcliente
TYPE t_sel RECORD
    c_codigo     INTEGER,
    c_nombre     STRING
END RECORD

-- Customer record; the names are the fields of the form cliente
TYPE t_cliente RECORD
    codigo     INTEGER,
    nombre     STRING,
    nif        STRING,
    direccion  STRING,
    cpostal    STRING,
    ciudad     STRING,
    provincia  STRING,
    pais       STRING,
    telefono   STRING,
    email      STRING,
    tipo       STRING,
    latitud    DECIMAL(9,6),
    longitud   DECIMAL(9,6)
END RECORD

-- =============================================================================
#+ Runs the customers window until the user leaves it.
-- =============================================================================

PUBLIC FUNCTION mantener() RETURNS ()

  DEFINE l_fila DYNAMIC ARRAY OF t_fila
  DEFINE l_cod INTEGER
  DEFINE l_row INTEGER

  OPEN WINDOW w5 WITH FORM "clientes" ATTRIBUTE(text=%"win.clientes")
  MESSAGE %"msg.salir"
  CALL cargar(l_fila)
  DISPLAY ARRAY l_fila TO s_clientes.* ATTRIBUTES(UNBUFFERED, ACCEPT=FALSE, DOUBLECLICK=modificar)

    BEFORE ROW
      CALL acciones(DIALOG, l_fila, DIALOG.getCurrentRow("s_clientes"))

    ON ACTION alta ATTRIBUTES(TEXT=%"accion.alta", IMAGE="new")
      LET l_cod = editar(NULL)
      IF l_cod IS NOT NULL THEN
        CALL cargar(l_fila)
        CALL situar(DIALOG, l_fila, buscar(l_fila, l_cod))
      END IF

    ON ACTION modificar ATTRIBUTES(ROWBOUND, TEXT=%"accion.modificar", IMAGE="edit", DEFAULTVIEW=YES)
      LET l_row = DIALOG.getCurrentRow("s_clientes")
      LET l_cod = editar(l_fila[l_row].c_codigo)
      IF l_cod IS NOT NULL THEN
        CALL cargar(l_fila)
        CALL situar(DIALOG, l_fila, buscar(l_fila, l_cod))
      END IF

    ON ACTION baja ATTRIBUTES(ROWBOUND, TEXT=%"accion.baja", IMAGE="delete")
      LET l_row = DIALOG.getCurrentRow("s_clientes")
      IF lib_ui.confirmar(%"conf.baja.titulo", SFMT(%"conf.baja.cliente", l_fila[l_row].c_codigo, l_fila[l_row].c_nombre)) THEN
        IF borrar(l_fila[l_row].c_codigo) THEN
          CALL cargar(l_fila)
          IF l_row > l_fila.getLength() THEN
            LET l_row = l_fila.getLength()
          END IF
          CALL situar(DIALOG, l_fila, l_row)
        END IF
      END IF

    ON ACTION observaciones ATTRIBUTES(ROWBOUND, TEXT=%"accion.observaciones", IMAGE="check")
      LET l_row = DIALOG.getCurrentRow("s_clientes")
      LET l_cod = l_fila[l_row].c_codigo
      CALL observaciones(l_cod, l_fila[l_row].c_nombre)
      CALL cargar(l_fila)
      CALL situar(DIALOG, l_fila, buscar(l_fila, l_cod))

    ON ACTION cancel ATTRIBUTES(ACCELERATOR="f9")
      EXIT DISPLAY

    ON ACTION close
      EXIT DISPLAY

  END DISPLAY
  CLOSE WINDOW w5

END FUNCTION

-- Switches Delete on (shown) or off (hidden) according to the current row: a customer with albaranes cannot be
-- deleted. No row, no action.
PRIVATE FUNCTION acciones(d ui.Dialog, p_fila DYNAMIC ARRAY OF t_fila, p_row INTEGER) RETURNS ()

  DEFINE l_baja BOOLEAN

  LET l_baja = FALSE
  IF p_row >= 1 AND p_row <= p_fila.getLength() THEN
    IF p_fila[p_row].c_albaranes = 0 THEN
      LET l_baja = TRUE
    END IF
  END IF
  CALL d.setActionActive("baja", l_baja)
  -- an action that is not available is not shown at all
  CALL d.setActionHidden("baja", NOT l_baja)

END FUNCTION

-- Puts the cursor on a row (if there is one) and refreshes the actions: the cursor does not
-- always move, for instance when the row has just got its first albarán.
PRIVATE FUNCTION situar(d ui.Dialog, p_fila DYNAMIC ARRAY OF t_fila, p_row INTEGER) RETURNS ()

  IF p_row >= 1 AND p_row <= p_fila.getLength() THEN
    CALL d.setCurrentRow("s_clientes", p_row)
  END IF
  CALL acciones(d, p_fila, p_row)

END FUNCTION

-- =============================================================================
#+ Lets the user pick a customer from the list of customers, in the modal window w7.
#+
#+ @param p_codigo  Customer on which the cursor starts, NULL for the first one
#+
#+ @return Code of the chosen customer, NULL if the user cancelled
-- =============================================================================

PUBLIC FUNCTION seleccionar(p_codigo INTEGER) RETURNS INTEGER

  DEFINE l_fila DYNAMIC ARRAY OF t_sel
  DEFINE l_sel INTEGER
  DEFINE i INTEGER

  LET l_sel = NULL
  OPEN WINDOW w7 WITH FORM "selcliente" ATTRIBUTE(text=%"win.selcliente", style="dialog4")
  CALL cargar_sel(l_fila)
  DISPLAY ARRAY l_fila TO s_selcliente.* ATTRIBUTES(UNBUFFERED, DOUBLECLICK=accept)

    BEFORE DISPLAY
      -- start on the customer the albarán already has
      FOR i = 1 TO l_fila.getLength()
        IF l_fila[i].c_codigo = p_codigo THEN
          CALL DIALOG.setCurrentRow("s_selcliente", i)
          EXIT FOR
        END IF
      END FOR

    ON ACTION accept
      LET l_sel = l_fila[DIALOG.getCurrentRow("s_selcliente")].c_codigo
      EXIT DISPLAY

    ON ACTION cancel
      EXIT DISPLAY

  END DISPLAY
  CLOSE WINDOW w7
  RETURN l_sel

END FUNCTION

-- Loads the code and name of every customer into the selector array.
PRIVATE FUNCTION cargar_sel(p_fila DYNAMIC ARRAY OF t_sel) RETURNS ()

  DEFINE l_fila t_sel

  CALL p_fila.clear()
  TRY
    DECLARE c_seleccion CURSOR FOR
      SELECT clientes.codigo, clientes.nombre FROM clientes ORDER BY clientes.codigo
    FOREACH c_seleccion INTO l_fila.*
      CALL p_fila.appendElement()
      LET p_fila[p_fila.getLength()].* = l_fila.*
    END FOREACH
    FREE c_seleccion
  CATCH
    CALL p_fila.clear()
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
  END TRY

END FUNCTION

-- Loads every customer into the array with the number of its albaranes, marking (c_obs = "S") those
-- with observations. A database
-- error is shown and leaves the array empty.
PRIVATE FUNCTION cargar(p_fila DYNAMIC ARRAY OF t_fila) RETURNS ()

  DEFINE l_fila t_fila

  CALL p_fila.clear()
  TRY
    DECLARE c_clientes CURSOR FOR
      SELECT clientes.codigo, clientes.nombre, clientes.ciudad, clientes.provincia, clientes.telefono,
             (SELECT COUNT(*) FROM albaranes WHERE albaranes.cliente = clientes.codigo),
             CASE WHEN clientes.observaciones IS NULL THEN 'N' ELSE 'S' END
        FROM clientes
       ORDER BY clientes.codigo
    FOREACH c_clientes INTO l_fila.*
      -- not INTO p_fila[n + 1].*: the failed last fetch would leave an empty row at the end
      CALL p_fila.appendElement()
      LET p_fila[p_fila.getLength()].* = l_fila.*
    END FOREACH
    FREE c_clientes
  CATCH
    CALL p_fila.clear()
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
  END TRY

END FUNCTION

-- Row of the array holding a customer, 1 if there is none.
PRIVATE FUNCTION buscar(p_fila DYNAMIC ARRAY OF t_fila, p_codigo INTEGER) RETURNS INTEGER

  DEFINE i INTEGER

  FOR i = 1 TO p_fila.getLength()
    IF p_fila[i].c_codigo = p_codigo THEN
      RETURN i
    END IF
  END FOR
  RETURN 1

END FUNCTION

-- Reads a customer. Returns FALSE (after showing the error) if it cannot be read.
PRIVATE FUNCTION leer(p_codigo INTEGER) RETURNS (BOOLEAN, t_cliente)

  DEFINE l_cli t_cliente

  INITIALIZE l_cli TO NULL
  TRY
    SELECT clientes.codigo, clientes.nombre, clientes.nif, clientes.direccion, clientes.cpostal,
           clientes.ciudad, clientes.provincia, clientes.pais, clientes.telefono, clientes.email,
           clientes.tipo, clientes.latitud, clientes.longitud
      INTO l_cli.*
      FROM clientes
     WHERE clientes.codigo = $p_codigo
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE, l_cli.*
  END TRY
  IF sqlca.sqlcode = NOTFOUND THEN
    ERROR SFMT(%"error.cliente.noexiste", p_codigo)
    RETURN FALSE, l_cli.*
  END IF
  RETURN TRUE, l_cli.*

END FUNCTION

-- Opens the customer record to create (p_codigo NULL) or modify a customer and saves it.
-- Returns the code of the saved customer (given by the database when it is new), NULL if the
-- user cancelled or it could not be saved.
PRIVATE FUNCTION editar(p_codigo INTEGER) RETURNS INTEGER

  DEFINE l_cli t_cliente
  DEFINE l_nuevo, l_ok BOOLEAN
  DEFINE l_cod INTEGER

  LET l_nuevo = (p_codigo IS NULL)
  INITIALIZE l_cli TO NULL
  IF NOT l_nuevo THEN
    CALL leer(p_codigo) RETURNING l_ok, l_cli.*
    IF NOT l_ok THEN
      RETURN NULL
    END IF
  END IF

  OPEN WINDOW w4 WITH FORM "cliente" ATTRIBUTE(text=%"win.cliente")
  MESSAGE %"msg.salir"
  -- the code is a SERIAL: a new customer has none yet, so its field and label (a form field of its
  -- own, lcodigo, so that it can be hidden) are not shown
  CALL ui.Window.getCurrent().getForm().setFieldHidden("codigo", l_nuevo)
  CALL ui.Window.getCurrent().getForm().setFieldHidden("lcodigo", l_nuevo)
  IF NOT l_nuevo THEN
    DISPLAY %"cliente.codigo" TO lcodigo
  END IF
  LET int_flag = FALSE
  INPUT BY NAME l_cli.* ATTRIBUTES(UNBUFFERED, WITHOUT DEFAULTS = NOT l_nuevo)

    AFTER FIELD latitud
      IF l_cli.latitud IS NOT NULL AND (l_cli.latitud < -90 OR l_cli.latitud > 90) THEN
        ERROR %"error.latitud"
        NEXT FIELD latitud
      END IF

    AFTER FIELD longitud
      IF l_cli.longitud IS NOT NULL AND (l_cli.longitud < -180 OR l_cli.longitud > 180) THEN
        ERROR %"error.longitud"
        NEXT FIELD longitud
      END IF

    AFTER INPUT
      IF NOT int_flag THEN
        IF (l_cli.latitud IS NULL) != (l_cli.longitud IS NULL) THEN
          ERROR %"error.geoloc"
          NEXT FIELD latitud
        END IF
      END IF

    ON ACTION cancel ATTRIBUTES(ACCELERATOR="f9")
      LET int_flag = TRUE
      EXIT INPUT

  END INPUT
  CLOSE WINDOW w4
  IF int_flag THEN
    LET int_flag = FALSE
    RETURN NULL
  END IF
  CALL guardar(l_nuevo, l_cli.*) RETURNING l_ok, l_cod
  IF NOT l_ok THEN
    RETURN NULL
  END IF
  MESSAGE %"msg.guardado"
  RETURN l_cod

END FUNCTION

-- Inserts or updates a customer. Returns TRUE and its code (the SERIAL the database has just
-- given, for a new one), or FALSE (after showing the error) if it fails.
PRIVATE FUNCTION guardar(p_nuevo BOOLEAN, p_cli t_cliente) RETURNS (BOOLEAN, INTEGER)

  DEFINE l_cod INTEGER

  LET l_cod = p_cli.codigo
  TRY
    IF p_nuevo THEN
      INSERT INTO clientes (nombre, nif, direccion, cpostal, ciudad, provincia, pais,
                            telefono, email, tipo, latitud, longitud)
        VALUES ($p_cli.nombre, $p_cli.nif, $p_cli.direccion, $p_cli.cpostal,
                $p_cli.ciudad, $p_cli.provincia, $p_cli.pais, $p_cli.telefono, $p_cli.email,
                $p_cli.tipo, $p_cli.latitud, $p_cli.longitud)
      LET l_cod = sqlca.sqlerrd[2]
    ELSE
      UPDATE clientes
         SET nombre = $p_cli.nombre, nif = $p_cli.nif, direccion = $p_cli.direccion,
             cpostal = $p_cli.cpostal, ciudad = $p_cli.ciudad, provincia = $p_cli.provincia,
             pais = $p_cli.pais, telefono = $p_cli.telefono, email = $p_cli.email,
             tipo = $p_cli.tipo, latitud = $p_cli.latitud, longitud = $p_cli.longitud
       WHERE clientes.codigo = $p_cli.codigo
    END IF
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE, NULL
  END TRY
  RETURN TRUE, l_cod

END FUNCTION

-- Deletes a customer unless it has albaranes. Returns TRUE if it was deleted.
PRIVATE FUNCTION borrar(p_codigo INTEGER) RETURNS BOOLEAN

  DEFINE l_n INTEGER

  TRY
    SELECT COUNT(*) INTO l_n FROM albaranes WHERE albaranes.cliente = $p_codigo
    IF l_n > 0 THEN
      ERROR SFMT(%"error.cliente.albaranes", p_codigo, l_n)
      RETURN FALSE
    END IF
    DELETE FROM clientes WHERE clientes.codigo = $p_codigo
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN FALSE
  END TRY
  MESSAGE %"msg.borrado"
  RETURN TRUE

END FUNCTION

-- Edits the observations of a customer and saves them.
PRIVATE FUNCTION observaciones(p_codigo INTEGER, p_nombre STRING) RETURNS ()

  DEFINE l_texto STRING
  DEFINE l_ok BOOLEAN

  TRY
    SELECT clientes.observaciones INTO l_texto FROM clientes WHERE clientes.codigo = $p_codigo
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN
  END TRY
  CALL lib_ui.editar_observaciones(SFMT(%"desc.cliente", p_codigo, p_nombre), l_texto) RETURNING l_ok, l_texto
  IF NOT l_ok THEN
    RETURN
  END IF
  TRY
    UPDATE clientes SET observaciones = $l_texto WHERE clientes.codigo = $p_codigo
  CATCH
    ERROR SFMT(%"error.sql", sqlca.sqlcode, SQLERRMESSAGE)
    RETURN
  END TRY
  MESSAGE %"msg.guardado"

END FUNCTION
