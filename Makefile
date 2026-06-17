build:
	odin build . -out:align -o:speed

install: build
	cp ./align "${HOME}/.local/bin/"
