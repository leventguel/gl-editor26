(defpackage :gl-editor.core.colors
  (:use :cl)
  (:export :*color-table*
           :*default-theme*
           :define-color
           :color
           :theme-color
           :with-theme
           :validate-theme))

(in-package :gl-editor.core.colors)

(defvar *color-table* (make-hash-table :test 'equal))

(defmacro define-color (name r g b &optional (a 1.0))
  `(setf (gethash ,(string-downcase name) *color-table*)
         (list ,r ,g ,b ,a)))

(defun color (name)
  "Return RGBA list for named color or NIL."
  (gethash (string-downcase name) *color-table*))

;; ------------------------------------------------------------
;; SANE DEFAULT COLORS
;; ------------------------------------------------------------

(define-color "white"                    1.0 1.0 1.0)
(define-color "black"                    0.0 0.0 0.0)
(define-color "status-gray"              0.2 0.2 0.2)
(define-color "gray"                     0.5 0.5 0.5)
(define-color "light-gray"               0.12 0.12 0.12)
(define-color "dark-gray"                0.08 0.08 0.08)
(define-color "very-dark-gray"           0.05 0.05 0.05 0.95)
(define-color "red"                      1.0 0.0 0.0)
(define-color "green"                    0.0 1.0 0.0)
(define-color "blue"                     0.0 0.0 1.0)
(define-color "selection-blue"           0.25 0.45 0.95 0.35)
(define-color "modal-selection"          0.2 0.2 0.4 0.65)
(define-color "yellow"                   1.0 1.0 0.0)
(define-color "cyan"                     0.0 1.0 1.0)
(define-color "magenta"                  1.0 0.0 1.0)
(define-color "orange"                   1.0 0.5 0.0)
(define-color "somewhat-orange"          0.9 0.6 0.1)
(define-color "purple"                   0.5 0.0 0.5)
(define-color "brown"                    0.4 0.2 0.1)
(define-color "pink"                     1.0 0.75 0.8)
(define-color "modal-separator"          0.3 0.3 0.3 0.4)
(define-color "modal-hover"              0.2 0.2 0.2 0.5)
(define-color "terminal-green"    0.4 1.0 0.4)
(define-color "terminal-blue"     0.5 0.8 1.0)
(define-color "terminal-yellow"   1.0 0.9 0.3)
(define-color "search-match"      0.8 0.7 0.15 0.5)
(define-color "cursor-line"       0.12 0.12 0.15 0.5)
(define-color "border-gray"       0.35 0.35 0.35)

;; ------------------------------------------------------------
;; THEMES
;; ------------------------------------------------------------

#|
(defvar *default-theme*
  '((background         . "black")
    (text               . "white")
    (cursor             . "yellow")
    (selection          . "blue")
    (extended-whitespace . "dark-gray")
    (line-background    . "gray")))
|#

(defparameter *default-theme*
  '(("background"                  . "black")
    ("text"                        . "white")
    ("cursor"                      . "yellow")
    ("selection"                   . "selection-blue")
    ("line-background"             . "dark-gray")
    ("extended-whitespace"         . "light-gray")
    
    ;; UI colors
    ("ui-background"               . "dark-gray")
    ("ui-text"                     . "white")
    ("ui-selection"                . "selection")
    ("ui-status-background"        . "status-gray")
    ("ui-status-text"              . "pink")
    ("ui-menu-background"          . "dark-gray")
    ("ui-menu-text"                . "orange")
    ("ui-modal-background"         . "very-dark-gray")
    ("ui-modal-input-background"   . "black")
    ("ui-modal-text"               . "magenta")
    ("ui-modal-selection"          . "modal-selection")
    ("ui-modal-separator"          . "modal-separator")
    ("ui-modal-hover"              . "modal-hover")
    ("ui-border-color"             . "orange")
    ("ui-search-background"        . "very-dark-gray")
    ("ui-search-text"              . "white")
    ("ui-terminal-background"      . "black")
    ("ui-terminal-text"            . "white")
    ("ui-terminal-input"           . "somewhat-orange")
    ))

(defun theme-color (theme key)
  (let* ((key-name (string-downcase (string key)))
         (entry (assoc key-name theme :test #'string=)))
    (when entry
      (color (cdr entry)))))

(defmacro with-theme ((theme) &body body)
  `(let ((*current-theme* ,theme))
     ,@body))

(defun validate-theme (theme)
  (dolist (pair theme)
    (let* ((key (car pair))
           (rgba (color (cdr pair))))
      (when rgba
        (destructuring-bind (r g b a) rgba
          ;; forbid black-on-black
          (when (and (string= key :text)
                     (< (+ r g b) 0.05)) ; almost black
            (warn "Text color too dark for key ~a" key)))))))
