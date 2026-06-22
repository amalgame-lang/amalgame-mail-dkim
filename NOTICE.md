# NOTICE — amalgame-mail-dkim

## Authorship

Copyright 2026 Bastien Mouget. The Amalgame facade code in this
repository is original work — see `facade.am` and the `amalgame.toml`
manifest.

This package is part of the Amalgame ecosystem
([github.com/amalgame-lang/Amalgame](https://github.com/amalgame-lang/Amalgame)).

## License

Licensed under the Apache License, Version 2.0 — see `LICENSE`.

## Third-party content

None vendored. Pure Amalgame over `amalgame-crypto` (SHA-256 + RS256
signature). The standard Base64 (RFC 4648 §4) used for the DKIM bh=/b=
tags is implemented in-package.
