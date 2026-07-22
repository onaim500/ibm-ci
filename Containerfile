FROM registry.access.redhat.com/ubi9/ubi:latest

RUN dnf install -y python3 python3-pip openssh-clients make && \
    pip3 install ansible>=2.9 jinja2>=2.11 && \
    dnf clean all

WORKDIR /ibm-ci
COPY . .
