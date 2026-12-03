(defpackage :gl-editor.core.config
  (:use :cl :gl-editor.core.colors)
  (:export :*atlas*
           :*last-char-codepoint*
	   :*wrap-mode*
           :*current-editor*
           :*window-width*
           :*window-height*
	   :*row-gap*
           :*font-path*
           :*font-size*
           :*scrollbar-width*
           :*scrollbar-height*
           :*scrollbar-thickness*
           :*default-dir*
           :*default-file*
           :*mouse-wheel-delta*
           :*menu-bar-height*
	   :*terminal-height*
           :*status-bar-height*
           :*scrollbar-track-color*
           :*scrollbar-thumb-color*
           :*ui-padding-x*
           :*ui-padding-y*
           :*ui-menu-item-gap*
           :*ui-menu-left-margin*
           :*ui-status-left-margin*
	   :*math-layout-cache*
	   :*show-math-debug*
           ))

(in-package :gl-editor.core.config)


(defparameter *atlas* nil)
(defparameter *last-char-codepoint* nil)

;; ============================
;; Editor Layout Constants
;; ============================

(defparameter *current-editor* nil)

(defparameter *window-width*  1600)
(defparameter *window-height* 900)
(defparameter *row-gap* 1)

;; ============================
;; Font Constants
;; ============================

;; For Stage 1, this can be a bitmap font or TTF once FreeType is wired.
(defparameter *font-path* "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf")
(defparameter *font-size* 36)

;; ============================
;; Scrollbar Constants
;; ============================

(defparameter *scrollbar-width* 24)
(defparameter *scrollbar-height* 24)

(defparameter *scrollbar-thickness* 24)

(defparameter *scrollbar-track-color* '(0.15 0.15 0.15 1.0))
(defparameter *scrollbar-thumb-color* '(0.40 0.40 0.40 1.0))

;; ============================
;; Path Constants
;; ============================

(defparameter *default-dir* *default-pathname-defaults*)
(defparameter *default-file* "scratch.lisp")

;; ============================
;; Mouse Constants
;; ============================

(defparameter *mouse-wheel-delta* 0)

;; ============================
;; UI Layout Constants
;; ============================

(defparameter *menu-bar-height* 24)
(defparameter *status-bar-height* 24)
(defparameter *terminal-height* 200)

(defparameter *ui-padding-x* 8
  "Horizontal padding for UI text elements (menu, status bar, etc).")

(defparameter *ui-padding-y* 4
  "Vertical padding inside menu/status bars.")

(defparameter *ui-menu-item-gap* 12
  "Extra spacing between menu items beyond their text width.")

(defparameter *ui-menu-left-margin* 8
  "Left margin before first menu item.")

(defparameter *ui-status-left-margin* 8
  "Left margin before status text.")

;; ============================
;; Colors
;; ============================

(defvar *solarized-dark*
  '(("background"              . "dark-gray")
    ("text"                    . "light-gray")
    ("cursor"                  . "yellow")
    ("selection"               . "selection-blue")
    ("extended-whitespace"     . "gray")
    ("line-background"         . "black")))

#|
(let ((my-colors
       '((background         . "black")
         (text               . "white")
         (cursor             . "orange")
         (selection          . "cyan")
         (extended-whitespace . "purple")
         (line-background    . "dark-gray"))))
  (setf gl-editor.core.colors:*default-theme* my-colors))
|#

(defparameter *math-layout-cache* (make-hash-table :test 'equal))
(defparameter *show-math-debug* t)

(defparameter *wrap-mode* t)
