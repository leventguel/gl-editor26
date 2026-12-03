(defpackage :gl-editor.file-actions.file-action
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer
                :editor-buffers
                :editor-nodes
                :editor-cursor-x
                :editor-cursor-y
                :editor-scroll-x
                :editor-scroll-y
                :editor-visual-lines
                :editor-visual-layout-exclusive
                :editor-visual-layout-inclusive
                :editor-max-buffer-width
                :recompute-max-buffer-width
                :editor-strip-trailing-whitespace-on-save
                :editor-strip-final-empty-lines-on-save
                :editor-status-message
                :set-editor-status-message)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-lines
                :buffer-dirty-p
                :buffer-path
                :strip-trailing-whitespace
                :strip-final-empty-lines
                :load-buffer-from-file
                :save-buffer-to-file
                :buffer-max-line-length)
  (:import-from :gl-editor.render.editor
                :recompute-layout)
  (:export
   :editor-load-file
   :close-current-buffer
   :switch-to-buffer
   :switch-to-buffer-by-path
   :revert-current-buffer
   :next-buffer
   :previous-buffer
   :editor-save-file
   :load-file-action
   :save-file-action))

(in-package :gl-editor.file-actions.file-action)

(defun directory-p (path)
  (let ((p (probe-file path)))
    (and p
         ;; directories always end with slash in namestring
         (char= (char (namestring p) (1- (length (namestring p)))) #\/))))

(defun editor-load-file (editor path)

  (let* ((path (or path *default-dir*))
         (buf (unless (directory-p path)
                (load-buffer-from-file path))))

    ;; push new buffer onto stack
    (push buf (editor-buffers editor))

    ;; switch active buffer
    (setf (editor-buffer editor) buf)

    ;; reset cursor + scroll
    (setf (editor-cursor-x editor) 0)
    (setf (editor-cursor-y editor) 0)
    (setf (editor-scroll-x editor) 0)
    (setf (editor-scroll-y editor) 0)

    ;; invalidate ALL visual layout caches
    (setf (editor-visual-lines editor) nil)
    (setf (editor-visual-layout-exclusive editor) nil)
    (setf (editor-visual-layout-inclusive editor) nil)
    (setf (editor-nodes editor) nil)

    ;; recompute buffer width
    (recompute-max-buffer-width editor)

    ;; rebuild visual layout
    (recompute-layout editor)

    ;; status message
    (set-editor-status-message editor (format nil "Loaded ~A" path))))

(defun close-current-buffer (editor)
  (let* ((bufs (editor-buffers editor))
         (current (editor-buffer editor)))
    (cond
      ((<= (length bufs) 1)
       (set-editor-status-message editor "Cannot close last buffer"))
      (t
       (setf (editor-buffers editor)
             (remove current bufs :count 1))
       (setf (editor-buffer editor)
             (first (editor-buffers editor)))
       ;; rebuild layout
       (setf (editor-visual-lines editor) nil
             (editor-visual-layout-exclusive editor) nil
             (editor-visual-layout-inclusive editor) nil
             (editor-nodes editor) nil)
       (recompute-max-buffer-width editor)
       (recompute-layout editor)
       (set-editor-status-message editor "Closed buffer")))))

(defun switch-to-buffer (editor buf)
  (when (member buf (editor-buffers editor))
    (setf (editor-buffer editor) buf)

    ;; rebuild layout
    (setf (editor-visual-lines editor) nil)
    (setf (editor-visual-layout-exclusive editor) nil)
    (setf (editor-visual-layout-inclusive editor) nil)
    (setf (editor-nodes editor) nil)
    (recompute-max-buffer-width editor)
    (recompute-layout editor)

    (set-editor-status-message editor
      (format nil "Switched to ~A" (if (buffer-path buf) (buffer-path buf) "<unnamed>")))))

(defun switch-to-buffer-by-path (editor path)
  (let ((buf (find path (editor-buffers editor)
                   :key #'buffer-path :test #'equal)))
    (when buf
      (switch-to-buffer editor buf))))

(defun revert-current-buffer (editor)
  (let* ((buf (editor-buffer editor))
         (path (buffer-path buf)))
    (editor-load-file editor path)))

(defun next-buffer (editor)
  (let* ((bufs (editor-buffers editor))
         (current (editor-buffer editor))
         (idx (position current bufs)))
    (when idx
      (let ((next (nth (mod (1+ idx) (length bufs)) bufs)))
        (switch-to-buffer editor next)))))

(defun previous-buffer (editor)
  (let* ((bufs (editor-buffers editor))
         (current (editor-buffer editor))
         (idx (position current bufs)))
    (when idx
      (let ((prev (nth (mod (1- idx) (length bufs)) bufs)))
        (switch-to-buffer editor prev)))))

(defun editor-save-file (editor path)
  (let* ((buf (editor-buffer editor))
         (actual-path (or path (buffer-path buf))))

    ;; optional cleanup
    (when (editor-strip-trailing-whitespace-on-save editor)
      (strip-trailing-whitespace buf))

    (when (editor-strip-final-empty-lines-on-save editor)
      (strip-final-empty-lines buf))

    ;; now save
    (if actual-path
        (save-buffer-to-file buf actual-path)
        (set-editor-status-message editor "no PATH!"))

    ;; update buffer path if Save As was used
    (when path
      (setf (buffer-path buf) path))

    (set-editor-status-message editor
      (format nil "Saved ~A" actual-path))))

(defun load-file-action (editor path)
  (editor-load-file editor path))

(defun save-file-action (editor &optional path)
  (format t "~&SAVE-FILE-COMMAND called with path=~A~%" path)
  (if path
      (editor-save-file editor path)
      (format nil "no PATH!")))
