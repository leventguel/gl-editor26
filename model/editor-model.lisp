(defpackage :gl-editor.model.editor-model
  (:use :cl :gl-editor.core.config :gl-editor.fonts.glyph-atlas)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer
                :buffer-path
                :make-buffer-from-text)
  (:import-from :gl-editor.core.editor.editor-state
		:editor-buffer
		:editor-viewport
                :editor-buffers
                :editor-scroll-x
                :editor-scroll-y
                :editor-prev-scroll-x
                :editor-prev-scroll-y
                :editor-wrap-mode
                :editor-file-browser
                :make-editor
		:make-editor-viewport
                :recompute-max-buffer-width
                :editor-terminal
		:editor-logical-geometry-mode)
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
  (:import-from :gl-editor.canonical.canonical
		:make-canonical-selection)
  (:export :make-editor-model))

(in-package :gl-editor.model.editor-model)

(defun make-editor-model ()
  (let ((ed (make-editor
             :buffer (make-buffer-from-text "")
             :buffers '()
             :cursor-x 0
             :cursor-y 0
             :scroll-x 0
             :scroll-y 0
             :prev-scroll-x 0
             :prev-scroll-y 0
             :wrap-mode *wrap-mode*
             :file-browser nil
             :terminal
               (make-terminal
                 :active-p nil
                 :mode :lisp-repl
		 :backend-type :lisp-repl
		 :repl-package nil
		 :program-path nil
                 :cursor-x 0
                 :cursor-y 0
                 :scroll-x 0
                 :scroll-y 0
                 :viewport (make-editor-viewport :x 0 :y 0 :width 0 :height 0)
                 :viewport-x 0
                 :viewport-y 0
                 :viewport-width 0
                 :viewport-height 0
                 :lines (make-array 0 :adjustable t :fill-pointer 0)
                 :input-line "")
	         :canonical-selection (make-canonical-selection
                                   :logical-start (cons 0 0)
                                   :logical-end   (cons 0 0)
                                   :active-p nil
                                   :mode :linear)
		 :visual-layout-mode    :inclusive
		 :logical-geometry-mode :inclusive)))
    (setf (editor-buffers ed)
          (list (editor-buffer ed)))
    (setf (buffer-path (editor-buffer ed)) nil)
    (recompute-max-buffer-width ed)
    ed))
