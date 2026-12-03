(defpackage :gl-editor.fonts.glyph-atlas
  (:use :cl)
  (:export
   ;; glyph struct
   :glyph
   :make-glyph
   :glyph-u0 :glyph-v0 :glyph-u1 :glyph-v1
   :glyph-w :glyph-h
   :glyph-xoff :glyph-yoff
   :glyph-xadv

   ;; atlas struct (original fields)
   :glyph-atlas
   :make-glyph-atlas
   :glyph-atlas-texture-id
   :glyph-atlas-char-width
   :glyph-atlas-line-height
   :glyph-atlas-ascent
   :glyph-atlas-descent
   :glyph-atlas-scale
   :glyph-atlas-info
   :glyph-atlas-font-bytes
   :glyph-atlas-glyphs

   ;; math-related fields
   :glyph-atlas-x-height
   :glyph-atlas-cap-height
   :glyph-atlas-math-axis
   :glyph-atlas-italic-correction
   :glyph-atlas-superscript-shift-up
   :glyph-atlas-subscript-shift-down
   :glyph-atlas-fraction-bar-thickness
   :glyph-atlas-radical-gap
   :glyph-atlas-operator-size-table

   ;; functions
   :glyph-atlas-get-glyph))

(in-package :gl-editor.fonts.glyph-atlas)
;;; This file defines only the glyph and glyph-atlas structs and
;;; the accessor glyph-atlas-get-glyph

;; -----------------------------
;; Glyph metadata
;; -----------------------------
(defstruct glyph
  u0 v0 u1 v1   ;; UV rectangle
  w h           ;; glyph bitmap size
  xoff yoff     ;; bearing offsets
  xadv)         ;; advance width

;; -----------------------------
;; Atlas structure
;; -----------------------------

(defstruct glyph-atlas
  texture-id
  char-width
  line-height
  ascent
  descent
  scale
  info
  font-bytes
  glyphs ;; hash-table: codepoint → glyph struct

  ;; math-related metrics
  x-height          ; height of 'x'
  cap-height        ; height of 'H'
  math-axis         ; vertical axis (e.g. center of '+')
  italic-correction ; table: codepoint → float
  superscript-shift-up
  subscript-shift-down
  fraction-bar-thickness
  radical-gap
  operator-size-table) ; e.g. plist or hash-table for big operators


(defun glyph-atlas-get-glyph (atlas ch)
  (gethash (char-code ch) (glyph-atlas-glyphs atlas)))
