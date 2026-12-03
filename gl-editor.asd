(defsystem "gl-editor"
  :serial t
  :depends-on ("float-features"
               "cffi"
               "split-sequence"
               "bordeaux-threads"
               "cl-opengl"
               "cl-glfw3"
               "cl-ppcre"
               )

  :components
  (
   ;; ------------------------------------------------------------
   ;; 1. CORE (pure logic, pure data)
   ;; ------------------------------------------------------------
   (:module "stb"
     :components ((:file "stb-truetype")))

   (:module "fonts"
            :components ((:file "glyph-atlas")
                         (:file "font-metrics")
                         (:file "font-loader")))
   
   (:module "core"
     :components ((:file "colors")
                  (:file "config")
                  (:file "transform")
                  (:file "nodes")
                  (:file "geometry")
                  (:file "gl-init")))

   (:module "core/document"
	    :components ((:file "package")
			 (:file "boundary")
			 (:file "segment")
			 (:file "line")
			 (:file "position")
			 (:file "math")
			 (:file "document")))

   (:module "core/math-engine"
            :components ((:file "nodes")
                         (:file "parser")
			 (:file "caret-sites")
			 (:file "math-placement")
			 (:file "math-layout")
			 ))

   (:module "ast"
            :components ((:file "nodes")
                         (:file "tokens")
                         (:file "lexer")
                         (:file "math-wrapper")
                         (:file "language-dispatch")
                         (:file "parser")
                         (:file "incremental-update")))   
   
   (:module "core/buffer"
            :components ((:file "buffer-core")
                         (:file "buffer-rope")
                         (:file "buffer-mutation")
                         (:file "buffer-lines")
                         (:file "buffer-events")))

   (:module "core/math-logic"
	    :components ((:file "math-lines")
			 (:file "math-caret")))

   (:module "core/search"
            :components ((:file "match")
                         (:file "search-regex")
                         (:file "search-engine")
                         (:file "match-iterator")
                         (:file "search-selection")
                         (:file "search-viewport")
                         (:file "search-history")
                         (:file "incremental-search")
                         (:file "search-ui")))

   (:module "core/editor"
            :components ((:file "editor-state")))

   (:module "core/terminal"
            :components ((:file "terminal-state")
                         (:file "terminal-scroll")
                         (:file "terminal-backend")
			 (:file "terminal-input")
                         (:file "terminal-dispatch")))

   (:module "core/replace"
            :components ((:file "replace-engine")
                         (:file "replace-preview")))

   (:module "core/state-dependents"
            :components ((:file "display-map")
			 (:file "visual-lines")
                         (:file "editor-area-layout")
                         (:file "layout")
			 (:file "cursor-state")
                         (:file "patch-pasting")))

   (:module "core/search/search-commands"
            :components ((:file "search-commands")))

   (:module "syntax"
            :components ((:file "syntax-definitions")
                         (:file "grammar")
                         (:file "token-categories")))

   (:module "languages"
            :components ((:module "common-lisp-profile"
                                  :components ((:file "init")
                                               (:file "syntax")
                                               (:file "highlight")))
                         (:module "c-profile"
                                  :components ((:file "init")
                                               (:file "syntax")
                                               (:file "highlight")))
                         (:module "python-profile"
                                  :components ((:file "init")
                                               (:file "syntax")
                                               (:file "highlight")))))

   (:module "highlight"
            :components ((:file "highlight-engine")
                         (:file "theme")
                         (:file "dirty-regions")
                         (:file "incremental-highlight")))

   ;; ------------------------------------------------------------
   ;; 2. SYSTEMS (middle layer)
   ;; ------------------------------------------------------------
   
   (:module "canonical"
            :components ((:file "canonical")))
   
   (:module "selection"
            :components ((:file "selection")
                         (:file "selection-geometry")
                         (:file "selection-geometry-canonical")
                         (:file "selection-controller")))

   (:module "canonical-helpers"
            :components ((:file "canonical-helpers")
                         (:file "logical-geometry-helpers")))

   (:module "render"
	    :components ((:file "render-text")
			 (:file "math-box")
			 (:file "render-math")
			 (:file "render-node")
			 (:file "menu-bar")
			 (:file "search-bar")
			 (:file "terminal")
			 (:file "status-line")
			 (:file "render-scrollbars")
			 (:file "editor")))

   ;; ------------------------------------------------------------
   ;; 3. SYSTEMS (later layer)
   ;; ------------------------------------------------------------

   (:module "model"
            :components ((:file "editor-model")))

   (:module "file-actions"
            :components ((:file "file-action")))

   (:module "browsers"
            :components ((:file "buffer-browser")
                         (:file "file-browser")))

   (:module "clipboard"
            :components ((:file "clipboard-entry")
                          (:file "clipboard")
                          (:file "replay")))

   (:module "ops"
            :components ((:file "block-ops")))

   (:module "commands"
            :components ((:file "movement")
                         (:file "modes")
                         (:file "visual-layout-helpers")
                         (:file "terminal-commands")
                         (:file "commands" :depends-on ("visual-layout-helpers"))))

   (:module "scroll"
            :components ((:file "scroll-logic")
                         (:file "scroll-input")))

   ;; ------------------------------------------------------------
   ;; 4. UI (late layer)
   ;; ------------------------------------------------------------
   (:module "ui"
            :components ((:file "ui-modal")         ;; lowest-level UI
                         (:file "ui-core")          ;; depends on modal
                         (:file "ui-input")         ;; raw input only
                         (:file "ui-logic")         ;; new file with all UI logic
                         ))                         ;; depends on ui-core

   ;; ------------------------------------------------------------
   ;; 5. Editor
   ;; ------------------------------------------------------------
   (:module "editor"
            :components ((:file "editor-init")
                         ;; NEW: commands subsystem
                         (:file "editor-pointer")
                         (:file "input")))

   ;; ------------------------------------------------------------
   ;; 6. APP (final)
   ;; ------------------------------------------------------------
   (:module "app"
     :components ((:file "main")))
   ))
