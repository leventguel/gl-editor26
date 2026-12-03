(defpackage :gl-editor.ui.ui-core
  (:use :cl :gl-editor.core.config)
  (:import-from :gl-editor.core.search.search-ui
                :editor-search-state-ui-state
                :search-ui-state-active
                "SETF SEARCH-UI-STATE-ACTIVE"
                :search-ui-state-pattern
                "SETF SEARCH-UI-STATE-PATTERN"
                :search-ui-state-replacement
                "SETF SEARCH-UI-STATE-REPLACEMENT"
                :search-ui-state-active-field)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-modal
		:editor-scroll-y
                :editor-input-modal
                :editor-search-state)
  (:import-from :gl-editor.render.editor
                :recompute-editor-geometry
                :recompute-layout
		:recompute-scrollbars)
  (:import-from :gl-editor.ui.ui-modal
                :modal-x
                :modal-y
                :input-modal-x
                :input-modal-y
                :show-modal
                :hide-modal
                :show-input-modal
                :hide-input-modal)
  (:import-from :gl-editor.browsers.file-browser
                :show-file-browser
                :hide-file-browser)
  (:export :ui-show-file-browser
           :ui-hide-all
           :ui-show-save-as
           :ui-show-open-by-name))

(in-package :gl-editor.ui.ui-core)

(defun search-ui-open (editor)
  (let* ((es (editor-search-state editor))
         (ui (editor-search-state-ui-state es)))
    (setf (search-ui-state-active ui) t)
    (recompute-editor-geometry editor)
    (recompute-layout editor)
    (recompute-scrollbars editor)
    ;; clamp scroll-y to new max
    (multiple-value-bind (max-x max-y)
        (recompute-scrollbars editor)
      (setf (editor-scroll-y editor)
            (min (editor-scroll-y editor) max-y)))))

(defun search-ui-close (editor)
  (let* ((es (editor-search-state editor))
         (ui (editor-search-state-ui-state es)))
    (setf (search-ui-state-active ui) nil)
    (recompute-editor-geometry editor)
    (recompute-layout editor)
    (recompute-scrollbars editor)
    ;; clamp scroll-y to new max
    (multiple-value-bind (max-x max-y)
        (recompute-scrollbars editor)
      (setf (editor-scroll-y editor)
            (min (editor-scroll-y editor) max-y)))))

(defun ui-show-file-browser (editor &key directory x y)
  (hide-modal editor)
  (hide-input-modal editor)
  (show-file-browser editor :directory directory :x x :y y))

(defun ui-hide-all (editor)
  (hide-modal editor)
  (hide-input-modal editor)
  (hide-file-browser editor))

(defun ui-show-save-as (editor)
  (hide-modal editor)
  (hide-input-modal editor)
  (show-modal editor "Save As"
              '("Save As…")))

(defun ui-show-open-by-name (editor)
  (let ((m (editor-modal editor))
        (im (editor-input-modal editor)))
    (hide-modal editor)
    (hide-input-modal editor)
    (hide-file-browser editor)
    (show-modal editor "Open by name…"
                      '("Open File")
                      :x (modal-x m)
                      :y (modal-y m))))
