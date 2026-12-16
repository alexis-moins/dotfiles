help:
	@echo  'usage: make <target>'
	@echo  ''
	@echo  'Stow:'
	@echo  '  stow              - Stow the dotfiles'
	@echo  '  unstow            - Unstow the dotfiles'
	@echo  ''
	@echo  'Machine:'
	@echo  '  update            - Stow, then update brew packages and mise tools'

.PHONY: help stow unstow check dump install update

stow:
	stow --target="${HOME}" --verbose --dotfiles --adopt .

unstow:
	stow --verbose --dotfiles --delete --target="${HOME}" .

check:
	brew bundle check --global

dump:
	brew bundle dump --describe --global --no-vscode --force

install:
	brew bundle install --global

update: stow
	brew update
	brew bundle install --global
	brew upgrade
	mise install
