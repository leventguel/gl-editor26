(defpackage :gl-editor.fonts.font-loader
  (:use :cl
        :cffi
        :gl
        :gl-editor.stb.stb-truetype
        :gl-editor.fonts.glyph-atlas
        :gl-editor.fonts.font-metrics)
  (:import-from :sb-sys #:vector-sap)
  (:import-from :gl-editor.fonts.glyph-atlas
		:make-glyph
		:make-glyph-atlas)
  (:export :load-font))

(in-package :gl-editor.fonts.font-loader)

;; -----------------------------
;; Load a TTF font and build atlas
;; -----------------------------

(defun load-font (path pixel-height)
  (let* ((font-bytes (alexandria:read-file-into-byte-vector path))
         (info (cffi:foreign-alloc '(:struct stb-fontinfo)))
         (ok (stb-init-font info (sb-sys:vector-sap font-bytes) 0)))
    (unless (= ok 1)
      (error "Failed to init font"))

    (let* ((scale (stb-scale-for-pixel-height
                   info (float pixel-height 1.0f0)))
           ascent descent linegap)

      ;; vertical metrics
      (cffi:with-foreign-objects ((a :int) (d :int) (lg :int))
        (stb-get-font-vmetrics info a d lg)
        (setf ascent  (* scale (cffi:mem-ref a :int)))
        (setf descent (* scale (cffi:mem-ref d :int)))
        (setf linegap (* scale (cffi:mem-ref lg :int))))

      (let* ((atlas-w 1024)
             (atlas-h 1024)
             (pixels (make-array (* atlas-w atlas-h)
                                 :element-type '(unsigned-byte 8)
                                 :initial-element 0))
             (tex (gl:gen-texture))
             (glyphs (make-hash-table))
             (padding 4) ; SDF padding
             (onedge 128)
             (pixel-dist-scale 64.0f0))
        (let ((x 0) (y 0) (row-h 0))
          (loop for cp from 32 to 126 do
                ;; Special-case: space has no bitmap and no SDF, but has advance
                (when (= cp 32)
                  (cffi:with-foreign-objects ((adv :int) (lsb :int))
                    (stb-get-codepoint-hmetrics info cp adv lsb)
                    (let ((advance (* scale (cffi:mem-ref adv :int))))
                      (setf (gethash cp glyphs)
                            (make-glyph
                             :u0 0.0 :v0 0.0 :u1 0.0 :v1 0.0
                             :w 0 :h 0
                             :xoff 0 :yoff 0
                             :xadv advance))))
                  (continue))  ;; skip SDF/bitmap for space

                (cffi:with-foreign-objects ((w :int) (h :int)
                                            (xoff :int) (yoff :int))
                  (let* ((buf (stb-get-codepoint-sdf
                               info scale cp padding
                               onedge pixel-dist-scale
                               w h xoff yoff)))
                    (labels ((emit-glyph-from-buffer (buf gw gh xoff-val yoff-val)
                               ;; new row if needed
                               (when (> (+ x gw) atlas-w)
                                 (setf x 0)
                                 (incf y row-h)
                                 (setf row-h 0))
                               (setf row-h (max row-h gh))

                               ;; if this glyph would exceed atlas height, bail out cleanly
                               (when (> (+ y gh) atlas-h)
                                 (warn "Glyph atlas overflow: cannot pack glyph ~A (gw=~A gh=~A) into ~Ax~A"
                                       cp gw gh atlas-w atlas-h)
                                 (return-from load-font
                                   (make-glyph-atlas
                                    :texture-id tex
                                    :char-width 0
                                    :line-height (truncate (+ ascent (- descent) linegap))
                                    :ascent ascent
                                    :descent descent
                                    :scale scale
                                    :info info
                                    :font-bytes font-bytes
                                    :glyphs glyphs)))

                               ;; copy buffer into atlas (safe)
                               (dotimes (j gh)
                                 (let* ((row (+ y j))
                                        (row-start (* row atlas-w)))
                                   (when (>= row atlas-h)
                                     (warn "Skipping glyph rows for cp=~A: row=~A atlas-h=~A" cp row atlas-h)
                                     (return))
                                   (dotimes (i gw)
                                     (let* ((col (+ x i))
                                            (idx (+ row-start col))
                                            (src-idx (+ i (* j gw))))
                                       (when (and (>= idx 0)
                                                  (< idx (length pixels))
                                                  (>= src-idx 0)
                                                  (< src-idx (* gw gh)))
                                         (setf (aref pixels idx)
                                               (cffi:mem-aref buf :unsigned-char src-idx)))))))

                               ;; horizontal metrics
                               (cffi:with-foreign-objects ((adv :int) (lsb :int))
                                 (stb-get-codepoint-hmetrics info cp adv lsb)
                                 (let ((advance (* scale (cffi:mem-ref adv :int))))
                                   (setf (gethash cp glyphs)
                                         (make-glyph
                                          :u0 (coerce (/ x atlas-w) 'single-float)
                                          :v0 (coerce (/ y atlas-h) 'single-float)
                                          :u1 (coerce (/ (+ x gw) atlas-w) 'single-float)
                                          :v1 (coerce (/ (+ y gh) atlas-h) 'single-float)
                                          :w gw
                                          :h gh
                                          :xoff xoff-val
                                          :yoff yoff-val
                                          :xadv advance))))
                               (incf x gw)))
                      (unwind-protect
                           (let* ((gw (if (cffi:null-pointer-p buf) 0 (cffi:mem-ref w :int)))
                                  (gh (if (cffi:null-pointer-p buf) 0 (cffi:mem-ref h :int))))
                             (if (and (not (cffi:null-pointer-p buf))
                                      (>= gw 1) (>= gh 1))
                                 ;; SDF path OK
                                 (emit-glyph-from-buffer buf gw gh
                                                         (cffi:mem-ref xoff :int)
                                                         (cffi:mem-ref yoff :int))
                                 ;; SDF failed → bitmap fallback
                                 (progn
                                   (unless (= cp 32)
                                     (warn "SDF failed for cp=~A (gw=~A gh=~A). Trying bitmap fallback."
                                           cp gw gh))

                                   ;; Robust bitmap fallback using stbtt_GetCodepointBitmapBox
                                   (cffi:with-foreign-objects ((ix0 :int) (iy0 :int)
                                                               (ix1 :int) (iy1 :int))
                                     ;; Get robust bounding box
                                     (stb-get-codepoint-bitmap-box
                                      info cp scale scale
                                      ix0 iy0 ix1 iy1)

                                     (let* ((bw (- (cffi:mem-ref ix1 :int)
                                                   (cffi:mem-ref ix0 :int)))
                                            (bh (- (cffi:mem-ref iy1 :int)
                                                   (cffi:mem-ref iy0 :int))))

                                       (if (or (< bw 1) (< bh 1))
                                           ;; No bitmap possible → skip silently
                                           nil
                                           ;; Rasterize bitmap
                                           (let ((buf2 (cffi:foreign-alloc :unsigned-char
                                                                           :count (* bw bh))))
                                             (unwind-protect
                                                  (progn
                                                    ;; Render bitmap
                                                    (stb-make-bitmap
                                                     info buf2 bw bh bw
                                                     scale scale cp)

                                                    ;; Pack into atlas
                                                    (emit-glyph-from-buffer
                                                     buf2 bw bh
                                                     (cffi:mem-ref ix0 :int)
                                                     (cffi:mem-ref iy0 :int)))
                                               (cffi:foreign-free buf2))))))
                                   )))
                        (unless (cffi:null-pointer-p buf)
                          (c-free buf)))))))

          ;; upload atlas
          (gl:bind-texture :texture-2d tex)
          (gl:tex-image-2d :texture-2d 0 :red atlas-w atlas-h 0 :red :unsigned-byte pixels)

          ;; swizzle R→RGBA
          (gl:tex-parameter :texture-2d :texture-swizzle-r :red)
          (gl:tex-parameter :texture-2d :texture-swizzle-g :red)
          (gl:tex-parameter :texture-2d :texture-swizzle-b :red)
          (gl:tex-parameter :texture-2d :texture-swizzle-a :red)

          ;; SDF/bitmap both fine with linear filtering
          (gl:tex-parameter :texture-2d :texture-min-filter :linear)
          (gl:tex-parameter :texture-2d :texture-mag-filter :linear)

          ;; pick a representative glyph (monospace: any printable, e.g. #\M)
          (let* ((rep-code (char-code #\M))
                 (rep-glyph (or (gethash rep-code glyphs)
                                (gethash (char-code #\space) glyphs)
                                (loop for g being the hash-values of glyphs
                                      do (return g))))
                 (char-width (if rep-glyph
                                 (glyph-xadv rep-glyph)
                                 (progn
                                   (warn "No representative glyph found; using pixel-height as char-width fallback.")
                                   (float pixel-height 1.0f0))))
                 (atlas
                  (make-glyph-atlas
                   :texture-id tex
                   :char-width char-width
                   :line-height (truncate (+ ascent (- descent) linegap))
                   :ascent ascent
                   :descent descent
                   :scale scale
                   :info info
                   :font-bytes font-bytes
                   :glyphs glyphs)))

            ;; enrich atlas with math metrics
            (compute-basic-metrics atlas)
            (compute-italic-and-scripts atlas)
            (compute-bars-and-radicals atlas)
            (init-operator-size-table atlas)

            atlas))))))
