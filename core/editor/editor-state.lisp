(defpackage :gl-editor.core.editor.editor-state
  (:use :cl)
  
  ;; document
  (:import-from :gl-editor.core.document
		   ;; position
		#:document-position
		#:make-document-position
		#:document-position-line
		#:document-position-logical-column
		#:document-position-anchor
		#:document-position-kind
		)

  ;; buffer-core
  (:import-from :gl-editor.core.buffer.buffer-core
                ;; NEW API
                :buffer-rope
                :buffer-line
                :buffer-undo-stack
                :buffer-line-count
                :buffer-replace-line
                :buffer-copy-lines)

  ;; search-ui
  (:import-from :gl-editor.core.search.search-ui
                :editor-search-state-ui-state
		:editor-search-state-last-pattern
		:editor-search-state-last-replacement
		:editor-search-state-last-case-sensitive
		:editor-search-state-last-whole-word
		:editor-search-state-last-regex
                :make-editor-search-state
                :init-editor-search-state)

  (:export :editor
           :make-editor

           ;; cursor
           :editor-cursor-x
           :editor-cursor-y
           :editor-cursor-node
           :editor-cursor-visible-p
	   :editor-cursor-boundary
	   :editor-cursor-boundary-affinity
           :editor-goal-column
           :editor-cursor-mode
           :editor-cursor-geom
           :editor-cursor-mutation

           ;; vertical patch geometry
           :editor-vertical-col
           :editor-vertical-start-line
           :editor-vertical-end-line
           :editor-vertical-prev-mode

           ;; blink time
           :editor-last-blink-time

           ;; buffer
           :editor-buffer
           :editor-previous-buffer
           :editor-buffers

           ;; visual layout
           :editor-visual-lines
           :editor-visual-layout-mode
           :editor-visual-layout-exclusive
           :editor-visual-layout-inclusive

           ;; selection mode
           :editor-selection-mode

           ;; logical selection
           :editor-selection-active-p
           :editor-selection-mode
           :editor-selection-start-x
           :editor-selection-start-y
           :editor-selection-end-x
           :editor-selection-end-y

           ;; visual selection
           :editor-selection-start-vx
           :editor-selection-start-vy
           :editor-selection-end-vx
           :editor-selection-end-vy

           ;; clipboard
           :editor-clipboard
           :set-editor-clipboard

           ;; stack
           :editor-undo-stack
           :editor-redo-stack
           :editor-undo-in-progress

           ;; paste-ring
           :paste-ring
           :paste-ring-index

           ;; utility
           :insert-char-at
           :replace-char-at

           ;; snapshot/restore
           :snapshot-editor-state

           ;; insert/replace semantics
           :editor-global-mode

           ;; per row rectangles
           :editor-rect-end-x-per-row

           ;; modals
           :editor-modal
           :editor-input-modal

           ;; scrolling
           :editor-scroll-x
           :editor-scroll-y
           :editor-prev-scroll-x
           :editor-prev-scroll-y
           :editor-prev-scroll-y-buffer

           ;; wrap mode
           :editor-wrap-mode

           ;; drag behaviours
           :editor-dragging-scrollbar
           :editor-drag-offset
           :editor-min-thumb-size

           ;; viewport
           :editor-viewport
           :editor-viewport-x
           :editor-viewport-y
           :editor-viewport-width
           :editor-viewport-height
           :make-editor-viewport

	   ;; document position
	   :current-document-position
	   
           ;; nodes
           :editor-nodes

           ;; dynamic status messages
           :editor-status-message
           :set-editor-status-message
           :editor-status-message-clear-time
           :set-editor-status-message-clear-time

           ;; buffer width
           :editor-max-buffer-width
           :recompute-max-buffer-width

           ;; whitespace hygiene
           :editor-strip-trailing-whitespace-on-save
           :editor-strip-final-empty-newlines-on-save

           ;; browsers
           :editor-buffer-browser
           :editor-file-browser

           ;; search
           :editor-search-state
	   :editor-search-modal
	   :editor-search-modal-text
	   :editor-search-modal-cursor

           ;; following cursor
           :editor-follow-cursor-p

           ;; terminal
           :editor-terminal

           ;; selection semantics
           :editor-canonical-selection

           ;; logical geometry
           :editor-logical-geometry-mode

           ))

(in-package :gl-editor.core.editor.editor-state)

(defstruct editor
  ;; -----------------------------------------------------------------------------------
  ;; Cursor state (logical)
  ;; -----------------------------------------------------------------------------------
  (cursor-x 0)
  (cursor-y 0)
  (cursor-node nil)
  (cursor-visible-p t)
  (cursor-boundary nil)
  (cursor-boundary-affinity :normal)
  (goal-column 0)

  ;; -----------------------------------------------------------------------------------
  ;; Cursor mode + geometry + mutation context
  ;; -----------------------------------------------------------------------------------
  ;; mode: :linear, :rectangular, :visual-rectangular
  (cursor-mode :linear)

  ;; geometry: :horizontal, :vertical
  ;; Vertical geometry is activated by vertical paste and affects
  ;; HOME/END and clamping behavior.
  (cursor-geom :horizontal)

  ;; mutation: :none, :insert-horizontal, :delete-horizontal,
  ;;           :paste-horizontal, :paste-vertical, :delete-rectangular,
  ;;           :paste-rectangular, :paste-visual-rectangular
  (cursor-mutation :none)

  ;; -----------------------------------------------------------------------------------
  ;; Vertical patch geometry (for vertical paste)
  ;; -----------------------------------------------------------------------------------
  ;; When cursor-geom = :vertical, these fields describe the vertical
  ;; block inserted by paste-vertical-geom:
  ;;
  ;;   editor-vertical-col        : logical column of the patch
  ;;   editor-vertical-start-line : first line of the patch
  ;;   editor-vertical-end-line   : last line of the patch
  ;;
  ;; HOME/END and movement clamps use these values to provide correct
  ;; vertical navigation semantics.
  ;;
  ;; These fields are cleared when cursor-geom returns to :horizontal.
  (vertical-col nil)
  (vertical-start-line nil)
  (vertical-end-line nil)
  vertical-prev-mode

  ;; -----------------------------------------------------------------------------------
  ;; Cursor blink
  ;; -----------------------------------------------------------------------------------
  (last-blink-time 0.0)

  ;; -----------------------------------------------------------------------------------
  ;; Buffer (logical document)
  ;; -----------------------------------------------------------------------------------
  buffer
  (previous-buffer nil)
  buffers

  ;; -----------------------------------------------------------------------------------
  ;; Visual layout (visual-fragments + mapping) current active
  ;; -----------------------------------------------------------------------------------
  (visual-lines nil)

  ;; -----------------------------------------------------------------------------------
  ;; Visual layout mode indicator
  ;; -----------------------------------------------------------------------------------
  (visual-layout-mode :exclusive) ;; :exclusive (default) or :inclusive bounds

  ;; -----------------------------------------------------------------------------------
  ;; Visual layouts precomputed at runtime and stored
  ;; -----------------------------------------------------------------------------------
  visual-layout-exclusive
  visual-layout-inclusive

  ;; -----------------------------------------------------------------------------------
  ;; Selection state
  ;; -----------------------------------------------------------------------------------

  ;; logical selection
  (selection-active-p nil)
  (selection-mode :linear)
  (selection-start-x 0)
  (selection-start-y 0)
  (selection-end-x 0)
  (selection-end-y 0)

  ;; visual selection
  (selection-start-vx 0)
  (selection-start-vy 0)
  (selection-end-vx 0)
  (selection-end-vy 0)

  ;; ------------------------------------------------------------------------------------
  ;; Clipboard
  ;; ------------------------------------------------------------------------------------
  (clipboard nil)

  ;; ------------------------------------------------------------------------------------
  ;; Stack (undo/redo)
  ;; ------------------------------------------------------------------------------------
  undo-stack
  redo-stack
  (undo-in-progress nil)

  ;; ------------------------------------------------------------------------------------
  ;; Paste ring (cyclic undo)
  ;; ------------------------------------------------------------------------------------
  (paste-ring nil)
  (paste-ring-index 0)

  ;; ------------------------------------------------------------------------------------
  ;; insert versus replace semantics for columnar editing modes
  ;; ------------------------------------------------------------------------------------
  (global-mode t)   ;; t = insert, nil = replace

  ;; ------------------------------------------------------------------------------------
  ;; per row rectangles (for ladder wise selection etc.)
  ;; ------------------------------------------------------------------------------------
  (rect-end-x-per-row nil)                    ;; an alist or vector
  modal                                       ;; modals
  input-modal                                 ;; input modals
  (scroll-x 0)                                ;; horizontal scroll offset (columns)
  (scroll-y 0)                                ;; vertical scroll offset (rows)
  (prev-scroll-x 0)                           ;; remember where the scroll was
  (prev-scroll-y 0)                           ;; dito
  prev-scroll-y-buffer                        ;; remember the vertical coords in
                                              ;; buffer coord space
  wrap-mode                                   ;; wrapping mode ON or OFF
  dragging-scrollbar                          ;; NIL | :horizontal | :vertical
  drag-offset                                 ;; pixel offset inside thumb when dragging
  min-thumb-size                              ;; minimum pixel size for scrollbar thumb
  viewport                                    ;; editor viewport
                                              ;; distinct from window viewport
  nodes                                       ;; keep nodes synced
  (status-message "")                         ;; dynamic messages in the status-line
  status-message-clear-time                   ;; message clear time
  (max-buffer-width 0)                        ;; buffer state cache
  (strip-trailing-whitespace-on-save nil)     ;; whitespace hygiene
  (strip-final-empty-lines-on-save nil)       ;; dito

  (buffer-browser nil)                        ;; buffer-browser
  (file-browser nil)                          ;; file-browser

  (search-state (init-editor-search-state))   ;; search-ui stuff

  (search-modal nil)
  (search-modal-text "")
  (search-modal-cursor 0)

  follow-cursor-p                             ;; following the cursor or not
  terminal                                    ;; editor terminal-state
  canonical-selection                         ;; instance of canonical-selection
  logical-geometry-mode
  )

(defstruct (editor-viewport
             (:constructor make-editor-viewport
                           (&key x y width height)))
  x
  y
  width
  height)


(defun current-document-position (editor)

  (make-document-position
   :line (editor-cursor-y editor)
   :logical-column (editor-cursor-x editor)
   :kind :text
   :anchor nil))

(defun set-editor-clipboard (editor value)
  (format t "~&[clipboard set] ~S~%" value)
  (setf (editor-clipboard editor) value))

(defun set-editor-status-message (editor msg &optional duration)
  (setf (editor-status-message editor) msg)
  (if duration
      (setf (editor-status-message-clear-time editor)
            (+ (glfw:get-time) duration))
      (setf (editor-status-message-clear-time editor) nil)))

;;; -------------------------------------------------------------------------------------
;;; Low-level utility (safe helper)
;;; -------------------------------------------------------------------------------------

(defun insert-char-at (editor ch x y)
  "Insert character CH at logical column X and line Y in the editor buffer."
  (let* ((buf   (editor-buffer editor))
         (line  (buffer-line buf y))
         (len   (length line)))

    ;; pad with spaces if X is beyond end of line
    (when (> x len)
      (setf line (concatenate 'string
                              line
                              (make-string (- x len)
                                           :initial-element #\Space)))
      (buffer-replace-line buf y line))
    
    ;; now insert CH at position X
    (let* ((new-line (concatenate 'string
                                  (subseq line 0 x)
                                  (string ch)
                                  (subseq line x)))
           (new-len  (length new-line)))

      ;; store updated line
      (buffer-replace-line buf y new-line)

      ;; update max buffer width
      (when (> new-len (editor-max-buffer-width editor))
        (setf (editor-max-buffer-width editor) new-len)))))

(defun replace-char-at (editor ch x y)
  "Replace character CH at logical column X and line Y."
  (let* ((buf   (editor-buffer editor))
         (line  (buffer-line buf y))
         (len   (length line))
         new-line)

    (cond
      ;; overwrite inside line
      ((< x len)
       (setf new-line
             (concatenate 'string
                          (subseq line 0 x)
                          (string ch)
                          (subseq line (1+ x)))))

      ;; pad + overwrite
      (t
       (setf new-line
             (concatenate 'string
                          line
                          (make-string (- x len) :initial-element #\Space)
                          (string ch)))))

    ;; store updated line
    (buffer-replace-line buf y new-line)

    ;; update max buffer width
    (let ((new-len (length new-line)))
      (when (> new-len (editor-max-buffer-width editor))
        (setf (editor-max-buffer-width editor) new-len)))))

(defun recompute-max-buffer-width (editor)
  "Scan the buffer and update EDITOR-MAX-BUFFER-WIDTH."
  (let* ((buf (editor-buffer editor))
         (buffer-max 0))
    (loop for i from 0 below (buffer-line-count buf)
          for line = (buffer-line buf i)
          do (setf buffer-max (max buffer-max (length line))))
    (setf (editor-max-buffer-width editor) buffer-max)))

(defun snapshot-editor-state (editor)
  (unless (editor-undo-in-progress editor)
    (let ((buf-copy (buffer-copy-lines (editor-buffer editor))))
      (push (list :lines buf-copy
                  :cx (editor-cursor-x editor)
                  :cy (editor-cursor-y editor)
                  :mode (editor-selection-mode editor)
                  :sel-active (editor-selection-active-p editor)
                  :sel-start-x (editor-selection-start-x editor)
                  :sel-start-y (editor-selection-start-y editor)
                  :sel-end-x (editor-selection-end-x editor)
                  :sel-end-y (editor-selection-end-y editor))
            (editor-undo-stack editor))
      (format t "~&UNDO STACK SIZE: ~A~%" (length (editor-undo-stack editor))))))
