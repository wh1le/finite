.PHONY: build_image lint clean deploy_test_pi deploy_to_pi deploy tests

build_image:
	nix build .#nixosConfigurations.finite.config.system.build.sdImage

lint:
	nix run nixpkgs#nixfmt -- --check $(shell git ls-files '*.nix')
	nix run nixpkgs#statix -- check .
	nix run nixpkgs#deadnix -- --fail $(shell git ls-files '*.nix')

clean:
	sudo nix-collect-garbage -d

deploy_test_pi deploy_to_pi deploy: export FINITE_SSH_PUBLIC_KEY = $(shell \
	key="$$HOME/.ssh/id_rsa.pub"; \
	if [ -r "$$key" ] && ssh-keygen -l -f "$$key" >/dev/null 2>&1; then \
		awk '/^(ssh-|ecdsa-|sk-)/ { print $$1, $$2; exit }' "$$key"; \
	fi)

deploy_test_pi:
	NIX_SSHOPTS="-p 1234" nixos-rebuild test --impure \
		--flake path:.#finite \
		--target-host "$(or $(PI_USER),$(error PI_USER is required))@$(or $(PI_HOST),$(error PI_HOST is required))" \
		--sudo --ask-sudo-password

deploy_to_pi:
	NIX_SSHOPTS="-p 1234" nixos-rebuild switch --impure \
		--flake path:.#finite \
		--target-host "$(or $(PI_USER),$(error PI_USER is required))@$(or $(PI_HOST),$(error PI_HOST is required))" \
		--sudo --ask-sudo-password

deploy:
	nixos-rebuild switch --impure \
		--flake path:.#finite \
		--target-host pihole \
		--sudo \
		--ask-sudo-password

tests:
	nix build --no-link .#checks.x86_64-linux.module
