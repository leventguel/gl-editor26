(defpackage :gl-editor.stb.stb-truetype
  (:use :cl :cffi)
  (:export :stb-fontinfo
           :stb-init-font
           :stb-make-bitmap
           :stb-scale-for-pixel-height
           :stb-get-font-vmetrics
           :stb-get-codepoint-hmetrics
	   :stb-get-codepoint-bitmap-box
           :stb-get-codepoint-bitmap-box-subpixel
           :stb-get-codepoint-sdf
           :stb-get-codepoint-kern-advance
           :c-free))

(in-package :gl-editor.stb.stb-truetype)

(define-foreign-library stbtt
    (:unix "/home/inline/code/lisp/gl-editor26/libstbtt.so"))

(use-foreign-library stbtt)

(defcstruct stb-fontinfo
    (userdata :pointer)
  (data :pointer)
  (fontstart :int)
  (numglyphs :int)
  (loca :pointer)
  (head :pointer)
  (glyf :pointer)
  (hhea :pointer)
  (hmtx :pointer)
  (kern :pointer)
  (gpos :pointer)
  (svg :pointer)
  (index_map :pointer)
  (index_to_loc_format :int))

;; stbtt_InitFont
(defcfun ("stbtt_InitFont" stb-init-font) :int
  (info :pointer)
  (data :pointer)
  (offset :int))

;; stbtt_MakeCodepointBitmap (you already had this)
(defcfun ("stbtt_MakeCodepointBitmap" stb-make-bitmap) :void
  (info :pointer)
  (output :pointer)
  (out_w :int)
  (out_h :int)
  (out_stride :int)
  (scale_x :float)
  (scale_y :float)
  (codepoint :int))

;; NEW: stbtt_ScaleForPixelHeight
(defcfun ("stbtt_ScaleForPixelHeight" stb-scale-for-pixel-height) :float
  (info :pointer)
  (pixels :float))

;; NEW: stbtt_GetFontVMetrics
(defcfun ("stbtt_GetFontVMetrics" stb-get-font-vmetrics) :void
  (info :pointer)
  (ascent :pointer)
  (descent :pointer)
  (lineGap :pointer))

;; NEW: stbtt_GetCodepointHMetrics
(defcfun ("stbtt_GetCodepointHMetrics" stb-get-codepoint-hmetrics) :void
  (info :pointer)
  (codepoint :int)
  (advanceWidth :pointer)
  (leftSideBearing :pointer))

;; NEW: stbtt_GetCodepointBitmapBox (robust bounding box)
(defcfun ("stbtt_GetCodepointBitmapBox" stb-get-codepoint-bitmap-box) :void
  (info :pointer)
  (codepoint :int)
  (scale_x :float)
  (scale_y :float)
  (ix0 :pointer)
  (iy0 :pointer)
  (ix1 :pointer)
  (iy1 :pointer))

;; NEW: stbtt_GetCodepointBitmapBoxSubpixel
(defcfun ("stbtt_GetCodepointBitmapBoxSubpixel"
          stb-get-codepoint-bitmap-box-subpixel) :void
  (info :pointer)
  (codepoint :int)
  (scale_x :float)
  (scale_y :float)
  (shift_x :float)
  (shift_y :float)
  (ix0 :pointer)
  (iy0 :pointer)
  (ix1 :pointer)
  (iy1 :pointer))

;; SDF: stbtt_GetCodepointSDF
(defcfun ("stbtt_GetCodepointSDF" stb-get-codepoint-sdf) :pointer
  (info :pointer)
  (scale :float)
  (codepoint :int)
  (padding :int)
  (onedge-value :unsigned-char)
  (pixel-dist-scale :float)
  (width :pointer)
  (height :pointer)
  (xoff :pointer)
  (yoff :pointer))

;; SDF: stbtt_GetCodepointKernAdvance
(defcfun ("stbtt_GetCodepointKernAdvance" stb-get-codepoint-kern-advance) :int
  (info :pointer)
  (ch1 :int)
  (ch2 :int))

;; we need C free() to release the SDF buffer
(define-foreign-library libc
    (:unix "libc.so.6"))
(use-foreign-library libc)

(defcfun ("free" c-free) :void
  (ptr :pointer))

