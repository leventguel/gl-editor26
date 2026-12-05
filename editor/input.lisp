(defpackage :gl-editor.editor.input
  (:use :cl :gl-editor.core.config)
  (:import-from :glfw
                :get-clipboard-string
                :set-clipboard-string
                :*window*)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas-line-height)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-scroll-x
                :editor-scroll-y
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-buffer
                :editor-selection-mode
                :editor-clipboard
                :set-editor-clipboard
                :editor-dragging-scrollbar
		:editor-terminal)
  (:import-from :gl-editor.core.terminal.terminal-state
                :terminal
                :make-terminal
                :terminal-active-p
                "SETF TERMINAL-ACTIVE-P"
                :terminal-mode
                "SETF TERMINAL-MODE"
		:terminal-backend-type
		"SETF TERMINAL-BACKEND-TYPE"
		:terminal-repl-package
		"SETF TERMINAL-REPL-PACKAGE"
		:terminal-program-path
		"SETF TERMINAL-PROGRAM-PATH"
                :terminal-cursor-x
                "SETF TERMINAL-CURSOR-X"
                :terminal-cursor-y
                "SETF TERMINAL-CURSOR-Y"
                :terminal-scroll-x
                "SETF TERMINAL-SCROLL-X"
                :terminal-scroll-y
                "SETF TERMINAL-SCROLL-Y"
                :terminal-viewport
                "SETF TERMINAL-VIEWPORT"
                :terminal-viewport-x
                "SETF TERMINAL-VIEWPORT-X"
                :terminal-viewport-y
                "SETF TERMINAL-VIEWPORT-Y"
                :terminal-viewport-width
                "SETF TERMINAL-VIEWPORT-WIDTH"
                :terminal-viewport-height
                "SETF TERMINAL-VIEWPORT-HEIGHT"
                :terminal-lines
                "SETF TERMINAL-LINES"
                :terminal-input-line
                "SETF TERMINAL-LINE")
  (:import-from :gl-editor.selection.selection-controller
                :toggle-selection-mode)
  (:import-from :gl-editor.render.editor
                :recompute-layout
                :redraw-editor
		:toggle-search
		:toggle-terminal
                :toggle-wrap-mode)
  (:import-from :gl-editor.render.render-scrollbars
                :horizontal-thumb-hit-p
                :vertical-thumb-hit-p
                :horizontal-thumb-geometry
                :vertical-thumb-geometry)
  (:import-from :gl-editor.commands.modes
                :handle-key)
  (:import-from :gl-editor.commands.commands
                :insert-newline
                :insert-character
                :delete-backward
                :delete-forward
                :copy-selection-command
                :cut-selection-command
                :paste-command
                :paste-command-vertical
                :paste-command-vertical-parallel
                :undo-command
                :redo-command
                :page-up-command
                :page-down-command
                :toggle-terminal-command
                :terminal-set-mode-command
                :transpose-command
                :rotate-command
                :column-insert-command
                :fill-rectangle-command
                :start-vertical-overlay-command
                :end-vertical-overlay-command
                :load-file-command
                :save-buffer-command
                :close-buffer-command
                :revert-buffer-command
                :switch-buffer-command
                :switch-to-buffer-by-path-command
                :next-buffer-command
                :previous-buffer-command
		:toggle-follow-cursor-command
                :toggle-global-mode
                :toggle-visual-layout-mode-command
                :replay-last-paste
		:search-open-command
		:search-next-command
		:search-previous-command)
  (:import-from :gl-editor.scroll.scroll-logic
                :scrollbar-start-drag
                :scrollbar-start-drag-vertical
                :scrollbar-drag-update
                :scrollbar-drag-update-vertical
                :scroll-wheel-update)
  (:import-from :gl-editor.core.terminal.terminal-input
                :terminal-insert-char
                :terminal-backspace
                :terminal-submit-line)
  (:import-from :gl-editor.core.terminal.terminal-scroll
                :terminal-scroll-up
                :terminal-scroll-down)
  (:export :handle-char-event
	   :handle-terminal-char-event
	   :handle-terminal-key-event
           :handle-key-event))

(in-package :gl-editor.editor.input)

;;; ------------------------------------------------------------
;;; Character input (text insertion)
;;; ------------------------------------------------------------

(defun handle-char-event (editor codepoint)
  "Insert a Unicode codepoint as a character."
  (when (and (integerp codepoint)
             (<= 32 codepoint 126)) ;; printable ASCII
    (insert-character editor (code-char codepoint))))

(defun handle-terminal-char-event (editor codepoint)
    "Insert a Unicode codepoint as a character."
  (when (and (integerp codepoint)
             (<= 32 codepoint 126)) ;; printable ASCII
    (terminal-insert-char editor (code-char codepoint))))

(defun handle-terminal-key-event (editor key shift ctrl alt)
  (let ((ts (editor-terminal editor)))

    (when (and alt (eq key :t))
      (toggle-terminal editor)
      (return-from handle-terminal-key-event t))
    
    (case key
      (:enter
       (terminal-submit-line editor)
       (return-from handle-terminal-key-event t))
      (:escape
       (toggle-terminal-command editor)
       (return-from handle-terminal-key-event t))
      (:backspace
       (terminal-backspace editor)
       (return-from handle-terminal-key-event t))
      (:page-up
       (terminal-scroll-up editor)
       (return-from handle-terminal-key-event t))
      (:page-down
       (terminal-scroll-down editor)
       (return-from handle-terminal-key-event t))
      (:up
       (terminal-scroll-up editor)
       (return-from handle-terminal-key-event t))
      (:down
       (terminal-scroll-down editor)
       (return-from handle-terminal-key-event t))
      (t
       (handle-key editor key shift ctrl alt)))))

;;; ------------------------------------------------------------
;;; Key input (movement, selection, commands)
;;; ------------------------------------------------------------

(defun handle-key-event (editor key shift ctrl alt window)
  "Dispatch key events to movement, selection, and editing commands."
  (cond
    ;; ------------------------------------------------------------
    ;; Editing keys
    ;; ------------------------------------------------------------
    ((eq key :backspace)
     (delete-backward editor))

    ((eq key :delete)
     (delete-forward editor))

    ((eq key :enter)
     (insert-newline editor))

    ((eq key :page-up)
     (page-up-command editor))

    ((eq key :page-down)
     (page-down-command editor))


    ;; ------------------------------------------------------------
    ;; Clipboard
    ;; ------------------------------------------------------------

    ((and ctrl (eq key :c))
     (let ((text (copy-selection-command editor)))
       (when (and text (not (string= text "")))
         (glfw:set-clipboard-string text window))))

    ((and ctrl (eq key :x))
     (let ((text (cut-selection-command editor)))
       (when (and text (not (string= text "")))
         (glfw:set-clipboard-string text window))))

    ((and ctrl (eq key :u))
     (undo-command editor))

    ((and ctrl shift (eq key :v))
     (paste-command-vertical editor))

    ((and ctrl shift (eq key :o))
     (if (eq (editor-selection-mode editor) :vertical)
         (end-vertical-overlay-command editor)
         (start-vertical-overlay-command editor)))

    #|
    ((and ctrl shift (eq key :t))
     (transpose-command editor))
    |#
    ((and ctrl shift (eq key :r))
     (rotate-command editor))

    ((and ctrl shift (eq key :i))
     (column-insert-command editor #\X))

    ((and ctrl shift (eq key :f))
     (fill-rectangle-command editor #\*))

    ((and alt (eq key :f))
     (toggle-search editor)
     (if shift
	 (search-previous-command editor)
	 (search-next-command editor)))
    
    ((and ctrl shift (eq key :g))
     (toggle-global-mode editor))

    ((and ctrl shift (eq key :m))
     (toggle-selection-mode editor))

    ((and ctrl shift (eq key :w))
     (toggle-wrap-mode editor))

    ((and ctrl shift (eq key :u))
     (redo-command editor))

    ((and ctrl shift (eq key :p))
     (replay-last-paste editor))

    ((and ctrl shift (eq key :l))
     (toggle-visual-layout-mode-command editor))

    ((and ctrl (eq key :f))
     (toggle-follow-cursor-command editor))
    
    ((and ctrl (eq key :o))
     (load-file-command editor))

    ((and ctrl (eq key :w))
     (close-buffer-command editor))

    ((and ctrl (eq key :r))
     (revert-buffer-command editor))

    ((and ctrl (eq key :s))
     (save-buffer-command editor))

    ((and ctrl (eq key :p))
     (paste-command-vertical-parallel editor))

    ((and ctrl (eq key :right))
     (next-buffer-command editor))

    ((and ctrl (eq key :left))
     (previous-buffer-command editor))

    ((and ctrl (eq key :v))
     (let ((text (glfw:get-clipboard-string window)))
       (when (and text (not (string= text "")))
         ;; OS clipboard is always linear text
         ;; but do NOT overwrite internal clipboard
         (let ((clip (vector :linear text)))
           (paste-command editor)))))

    #|
    ((and ctrl shift (eq key :v))
     (let ((text (glfw:get-clipboard-string window)))
       (when (and text (not (string= text "")))
         (paste-command-vertical editor))))
    |#

    ;; ------------------------------------------------------------
    ;; Terminal
    ;; ------------------------------------------------------------

    ((and ctrl shift alt (eq key :t))
     (terminal-set-mode-command editor :lisp-repl))


    ((and alt (eq key :t))
     (toggle-terminal editor))

    ;; ------------------------------------------------------------
    ;; Movement + selection (delegated to modes)
    ;; ------------------------------------------------------------
    (t
     (handle-key editor key shift ctrl alt))))
