(define-module (suika-chan packages maths)
  #:use-module (guix gexp)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (nonguix build-system binary))
(define-public wolfram-engine
  (package
    (name "wolfram-engine")
    (version "15.0.0")
    (source (origin
      (method url-fetch)
      (uri (string-append
        "https://files.wolframcdn.com/packages/Debian/"
        version
        ".0/wolfram-engine_"
        version
        "_amd64.deb"))
      (sha256 (base32 "1n8ckgzbqmspsh1mkrkjqsyq1crgmnjgyvixxkyhnnm2ky617z61"))))
    (supported-systems '("x86_64-linux"))
    (build-system binary-build-system)
    (arguments (list
      #:validate-runpath? #f
      #:strip-binaries? #f
      #:patchelf-plan #~(let (
        (runpath (list (list
          "out"
          "/opt/Wolfram/WolframEngine/15.0/SystemFiles/Links/Databases/Python/executables/Linux-x86-64/distribution/_internal/"))))
        (list
          (list
            "opt/Wolfram/WolframEngine/15.0/SystemFiles/Kernel/Binaries/Linux-x86-64/wolframscript"
            runpath)))
      #:phases #~(modify-phases %standard-phases
        (add-after 'install 'symlink-wolframscript
          (lambda _
            (mkdir-p (string-append #$output "/bin"))
            (symlink
              (string-append
                #$output
                "/opt/Wolfram/WolframEngine/15.0/SystemFiles/Kernel/Binaries/Linux-x86-64/wolframscript")
              (string-append #$output "/bin/wolframscript")))))))
    (home-page "https://www.wolfram.com/engine/")
    (synopsis "Wolfram Engine computer algebra system")
    (description "Wolfram Engine provides the Wolfram Language for pre-production software development. It includes WolframScript for running Wolfram Language code from the command line.")
    (license #f)))

