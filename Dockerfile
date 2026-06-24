FROM semgrep/semgrep:latest

WORKDIR /src

ENTRYPOINT ["semgrep"]
CMD ["--help"]
