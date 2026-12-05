# Clean-machine test: docker build --build-arg BASE=ubuntu:22.04 -f test/Dockerfile .
ARG BASE=debian:trixie
FROM ${BASE} AS installed
ENV DEBIAN_FRONTEND=noninteractive
# docker images exclude /usr/share/doc; real machines have it (22.04 fzf keeps key-bindings.zsh there)
RUN rm -f /etc/dpkg/dpkg.cfg.d/excludes
RUN apt-get update -qq && apt-get install -y -qq sudo ca-certificates curl git >/dev/null \
 && useradd -m -s /bin/bash tester && echo 'tester ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/tester
USER tester
WORKDIR /home/tester/dotfiles
COPY --chown=tester . .
ENV GIT_NAME=Test GIT_EMAIL=test@example.com
RUN ./install
RUN ./install gui
# second run must be a no-op and not fail
RUN ./install link
FROM installed AS checked
RUN bash test/check.sh
