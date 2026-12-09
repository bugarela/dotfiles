;; -*- no-byte-compile: t; -*-
;;; $DOOMDIR/packages.el

;; To install a package with Doom you must declare them here and run 'doom sync'
;; on the command line, then restart Emacs for the changes to take effect -- or

(package! mixed-pitch)
(package! pinentry)
(package! org-roam-bibtex :recipe (:host github :repo "org-roam/org-roam-bibtex"))
(package! org-present)
(package! org-bullets)
(package! org-ref)
(package! org-download)
(package! org-special-block-extras)
(package! sqlformat)
(package! goto-last-change)
(package! popup-kill-ring)
(package! git-link)
(package! flymake-shellcheck)
(package! web-mode)
(package! fish-mode)
(package! go-projectile)
(package! org-d20)
(package! hlint-refactor)
(package! hindent)
(package! autothemer)
(package! ox-typst)
(package! prettier)

(package! scroll-on-jump)
(package! ob-mermaid)

(package! tla-mode :recipe (:host github :repo "valschneider/tla-mode"))

(package! gitconfig-mode
  :recipe (:host github :repo "magit/git-modes"
           :files ("gitconfig-mode.el")))
(package! gitignore-mode
  :recipe (:host github :repo "magit/git-modes"
           :files ("gitignore-mode.el")))

(package! copilot
  :recipe (:host github :repo "copilot-emacs/copilot.el" :files ("*.el" "dist")))
(package! copilot-chat)
(package! gptel)

;; Install from my fork to include heading level on the ids and avoid duplications
(package! ox-html-stable-ids
  :recipe (:host github :repo "bugarela/ox-html-stable-ids.el"))

(package! org-inline-pdf
  :recipe (:host github :repo "shg/org-inline-pdf.el" :files ("*.el")))

(package! tla-input
  :recipe (:host github :repo "bugarela/tla-input" :files ("*.el")))

(package! typst-mode
  :recipe (:host codeberg :repo "meow_king/typst-ts-mode" ))
(package! typst-preview
  :recipe (:host github :repo "havarddj/typst-preview.el"))

(package! majutsu :recipe (:host github :repo "0WD0/majutsu"))
;; Doom pins transient 0.12.0, whose macros lack Emacs 31's `autoload-macro'
;; declaration, so autoloads of packages using `transient-define-prefix' break.
(package! transient :pin "0cacc84ff0c7df126e194666ff8b8a1e6082e796") ; v0.13.8
(package! lilypond-mode
  :recipe (:host github :repo "emacsmirror/lilypond" :files ("elisp/*.el")))
;; Pinned to the commit whose code was read before installing.
(package! org-table-wrap
  :recipe (:host github :repo "benthamite/org-table-wrap")
  :pin "a13daf6a3884741ee8dc89597f88efd4132288e9")

;; To install SOME-PACKAGE from MELPA, ELPA or emacsmirror:
;; (package! some-package)

;; To install a package directly from a remote git repo, you must specify a
;; `:recipe'. You'll find documentation on what `:recipe' accepts here:
;; https://github.com/radian-software/straight.el#the-recipe-format
;; (package! another-package
;;   :recipe (:host github :repo "username/repo"))

;; If the package you are trying to install does not contain a PACKAGENAME.el
;; file, or is located in a subdirectory of the repo, you'll need to specify
;; `:files' in the `:recipe':
;; (package! this-package
;;   :recipe (:host github :repo "username/repo"
;;            :files ("some-file.el" "src/lisp/*.el")))

;; If you'd like to disable a package included with Doom, you can do so here
;; with the `:disable' property:
;; (package! builtin-package :disable t)

;; You can override the recipe of a built in package without having to specify
;; all the properties for `:recipe'. These will inherit the rest of its recipe
;; from Doom or MELPA/ELPA/Emacsmirror:
;; (package! builtin-package :recipe (:nonrecursive t))
;; (package! builtin-package-2 :recipe (:repo "myfork/package"))

;; Specify a `:branch' to install a package from a particular branch or tag.
;; This is required for some packages whose default branch isn't 'master' (which
;; our package manager can't deal with; see radian-software/straight.el#279)
;; (package! builtin-package :recipe (:branch "develop"))

;; Use `:pin' to specify a particular commit to install.
;; (package! builtin-package :pin "1a2b3c4d5e")


;; Doom's packages are pinned to a specific commit and updated from release to
;; release. The `unpin!' macro allows you to unpin single packages...
;; (unpin! pinned-package)
;; ...or multiple packages
;; (unpin! pinned-package another-pinned-package)
;; ...Or *all* packages (NOT RECOMMENDED; will likely break things)
;; (unpin! t)
