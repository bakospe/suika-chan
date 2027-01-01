(define-module (suika-chan systems guix-infra)
  #:use-module (srfi srfi-1)
  #:use-module (ice-9 match)
  #:use-module (gnu)
  #:use-module (gnu packages admin)
  #:use-module (gnu packages commencement)
  #:use-module (gnu packages compression)
  #:use-module (gnu packages curl)
  #:use-module (gnu packages gnupg)
  #:use-module (gnu packages linux)
  #:use-module (gnu packages package-management)
  #:use-module (gnu packages python)
  #:use-module (gnu packages rsync)
  #:use-module (gnu packages ssh)
  #:use-module (gnu packages text-editors)
  #:use-module (gnu packages tls)
  #:use-module (gnu packages tmux)
  #:use-module (gnu packages version-control)
  #:use-module (gnu services networking)
  #:use-module (gnu services shepherd)
  #:use-module (gnu services ssh)
  #:use-module (gnu machine hetzner)
  #:use-module (guix gexp)
  #:use-module (suika-chan packages ai)
  #:use-module (suika-chan packages ci)
  #:use-module (suika-chan services docker-binary))
(define %base-openssh-configuration
  (openssh-configuration
    (openssh openssh-sans-x)
    (permit-root-login 'prohibit-password)
    (password-authentication? #f)
    (extra-content "StreamLocalBindUnlink yes\n")))
(define-public (make-base-vps-operating-system hetzner-server-type)
  (let ((base-operating-system (make-hetzner-os hetzner-server-type)))
    (operating-system
      (inherit base-operating-system)
      (host-name "base-vps")
      (users (cons
        (user-account
          (name "app")
          (group "users")
          (supplementary-groups '(
            "docker")))
        (operating-system-users base-operating-system)))
      (sudoers-file (plain-file
        "sudoers"
        (string-append
          (plain-file-content %sudoers-specification)
          "app ALL=(ALL) NOPASSWD: ALL\n")))
      (packages (cons*
        curl
        fastfetch-minimal
        git
        gnupg
        guix-infra
        htop
        iptables
        nano
        pigz
        rsync
        second-guix
        stow
        tmux
        (operating-system-packages base-operating-system)))
      (services (cons*
        (service ntp-service-type)
        (service docker-binary-service-type)
        (simple-service 'my-base-service shepherd-root-service-type (list
          (shepherd-service
            (provision '(firewall-configurator))
            (one-shot? #t)
            (start #~(lambda ()
              (system (string-append
                "PATH=\"/run/current-system/profile/sbin\" && "
                "iptables -P INPUT DROP && "
                "iptables -P FORWARD DROP && "
                "iptables -A INPUT -p tcp --dport 22 -j ACCEPT && "
                "iptables -A INPUT -p icmp -j ACCEPT && "
                "iptables -A INPUT -i lo -j ACCEPT && "
                "iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT"))
              #t)))))
        (extra-special-file
          "/home/app/.gnupg/gpg.conf"
          (plain-file
            "gpg.conf"
            "pinentry-mode loopback\nno-symkey-cache\n"))
        (modify-services (operating-system-user-services base-operating-system)
          (openssh-service-type config => %base-openssh-configuration))))
      (file-systems (append
        (list
          (file-system
            (mount-point "/home/app/stuff")
            (device (string-append "/dev/disk/by-id/" (or (getenv "STUFF_DISK_ID") "")))
            (type "ext4")
            (mount-may-fail? #t))
          (file-system
            (mount-point "/var/lib/docker")
            (device (string-append "/dev/disk/by-id/" (or (getenv "DOCKER_DISK_ID") "")))
            (type "ext4")
            (mount-may-fail? #t)))
        %control-groups
        (operating-system-file-systems base-operating-system)))
      (swap-devices (list (swap-space (target "/swapfile")))))))
(define-public docker-base-operating-system
  (operating-system
    (initrd-modules '())
    (host-name "docker-base")
    (users (cons
      (user-account
        (name "app")
        (group "users"))
      %base-user-accounts))
    (skeletons (remove
      (match-lambda ((name _) (string=? name ".bash_profile")))
      (default-skeletons)))
    (services (cons*
      (simple-service 'dummy-networking shepherd-root-service-type (list
        (shepherd-service
          (provision '(networking))
          (start #~(lambda _ #t)))))
      (extra-special-file
        "/etc/profile.d/environment.sh"
        (plain-file
          "environment.sh"
          (string-append
            "export COLORTERM=truecolor\n"
            "export EDITOR=nano\n"
            "export LC_COLLATE=C\n"
            "export LD_LIBRARY_PATH=/usr/lib:/usr/lib64:/usr/lib/x86_64-linux-gnu:$LD_LIBRARY_PATH\n"
            "export PATH=/usr/bin:$PATH\n")))
      %base-services))
    (essential-services
      (modify-services
        (operating-system-default-essential-services this-operating-system)
        (delete host-name-service-type)
        (etc-service-type files => (remove
          (match-lambda ((name _) (string=? name "hostname")))
          files))))
    (file-systems %base-file-systems)
    (bootloader (bootloader-configuration
      (bootloader grub-bootloader)
      (targets '("/dev/null"))))))
(define-public devcontainer-operating-system
  (operating-system
    (inherit docker-base-operating-system)
    (host-name "devcontainer")
    (packages (cons*
      codex
      gcc-toolchain
      git
      opencode
      openssl
      tmux
      (operating-system-packages docker-base-operating-system)))
    (services (cons*
      (service openssh-service-type (openssh-configuration
        (inherit %base-openssh-configuration)
        (port-number 2222)))
      (extra-special-file "/lib64" "/run/current-system/profile/lib")
      (extra-special-file "/usr/lib64" "/lib64")
      (modify-services (operating-system-user-services docker-base-operating-system)
        (guix-service-type config => (guix-configuration
          (inherit config)
          (extra-options '("--allow-aslr")))))))))
(define-public devcontainer-quick-operating-system
  (operating-system
    (inherit devcontainer-operating-system)
    (packages (cons
      python-wrapper
      (operating-system-packages devcontainer-operating-system)))))
(define-public (bake-in-ssh-key base-operating-system)
  (let (
    (key (local-file (assume-valid-file-name (or
      (getenv "SSH_PUBKEY_FILEPATH")
      "./id_ed25519.pub")))))
    (operating-system
      (inherit base-operating-system)
      (services
        (modify-services (operating-system-user-services base-operating-system)
          (openssh-service-type config => (openssh-configuration
            (inherit config)
            (authorized-keys (cons*
              (list "root" key)
              (list "app" key)
              (openssh-configuration-authorized-keys config))))))))))

