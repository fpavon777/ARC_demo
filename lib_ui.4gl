-- =============================================================================
#+ Dialogs shared by the maintenance windows: the yes/no question and the
#+ editor of the observations of a record.
#+
#+ Loaded from app_demo.4gl once the application language has been set, so every
#+ %"key" literal of this module is resolved in the user's language.
-- =============================================================================

-- =============================================================================
#+ Asks a yes/no question in a modal dialog.
#+
#+ Replacement for the legacy fgl_winquestion(), which does not exist in
#+ Genero 6. Rendered as a modal window by GBC/GDC and as a prompt by Arc.
#+
#+ @param title  Dialog title
#+ @param text   Question shown to the user
#+
#+ @return TRUE if the user answered yes
-- =============================================================================

PUBLIC FUNCTION confirmar(title STRING, text STRING) RETURNS BOOLEAN

  DEFINE l_yes BOOLEAN

  LET l_yes = FALSE
  MENU title ATTRIBUTES(STYLE="dialog", COMMENT=text, IMAGE="question")
    ON ACTION yes ATTRIBUTES(TEXT=%"conf.si")
      LET l_yes = TRUE
    ON ACTION no ATTRIBUTES(TEXT=%"conf.no")
      LET l_yes = FALSE
  END MENU
  RETURN l_yes

END FUNCTION

-- =============================================================================
#+ Edits the observations (free text) of an albarán or a customer.
#+
#+ Opens the modal window w3 (form desc) with the text in a text edit. When the user
#+ accepts, asks for confirmation; if the answer is no the editing goes on.
#+
#+ @param p_contexto  What the text belongs to, shown above it (read-only)
#+ @param p_texto     Current text, NULL if there is none
#+
#+ @return TRUE if the user accepted, and the new text (NULL when it was emptied)
-- =============================================================================

PUBLIC FUNCTION editar_observaciones(p_contexto STRING, p_texto STRING) RETURNS (BOOLEAN, STRING)

  DEFINE l_texto STRING
  DEFINE l_ok BOOLEAN

  LET l_texto = p_texto
  LET l_ok = FALSE
  OPEN WINDOW w3 WITH FORM "desc" ATTRIBUTE(text=%"win.desc", style="dialog4")
  MESSAGE %"msg.salir"
  DISPLAY p_contexto TO contexto
  WHILE TRUE
    LET int_flag = FALSE
    INPUT l_texto FROM observaciones ATTRIBUTES(UNBUFFERED, WITHOUT DEFAULTS)
      ON ACTION cancel ATTRIBUTES(ACCELERATOR="f9")
        LET int_flag = TRUE
        EXIT INPUT
    END INPUT
    IF int_flag THEN
      EXIT WHILE
    END IF
    IF confirmar(%"conf.desc.titulo", %"conf.desc.texto") THEN
      LET l_ok = TRUE
      EXIT WHILE
    END IF
  END WHILE
  LET int_flag = FALSE
  CLOSE WINDOW w3
  IF l_texto.getLength() = 0 THEN
    LET l_texto = NULL
  END IF
  RETURN l_ok, l_texto

END FUNCTION
