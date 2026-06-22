# amalgame-mail-dkim

**DKIM signing** (RFC 6376, `rsa-sha256`, relaxed/relaxed) for the native
Amalgame mail server (Phase 6, deliverability). Signs an outgoing message
so receivers (Gmail / Outlook) can verify it really came from the domain
— one of the three pillars (SPF / **DKIM** / DMARC) that get self-hosted
mail accepted instead of junked.

Pure Amalgame over [`amalgame-crypto`](https://github.com/amalgame-lang/amalgame-crypto)
(SHA-256 + RS256). See
[`native-mail-server.md`](https://github.com/amalgame-lang/Amalgame/blob/main/docs/proposals/native-mail-server.md).

## Usage

```amalgame
import Amalgame.Mail.Dkim
import Amalgame.Crypto

// load the operator's private key (generated with openssl — see the
// deliverability runbook) or generate one:
let key: JwsKey = JwsKey.FromPemPrivate(pem)      // or JwsKey.GenerateRs256()

let signed: string = Dkim.Sign(message, key, "family.neitsab.fr", "sel1")
// → `message` with a DKIM-Signature header prepended; send `signed`.

let ok: bool = Dkim.Verify(signed, key)            // self-contained check
```

`Dkim.Sign` signs `From`/`To`/`Subject`/`Date` (those present) plus the
body hash, with `a=rsa-sha256; c=relaxed/relaxed`. `Dkim.Verify` is a
self-contained oracle (recomputes the body hash and checks the signature
with the given key); a real receiver instead fetches the public key from
the `<selector>._domainkey.<domain>` DNS TXT record.

## Publishing the public key (DNS)

Generate the keypair and the `p=` value with openssl:

```sh
openssl genrsa -out dkim-private.pem 2048
openssl rsa -in dkim-private.pem -pubout -outform DER 2>/dev/null | openssl base64 -A
```

Publish a TXT record at `sel1._domainkey.family.neitsab.fr`:

```
v=DKIM1; k=rsa; p=<the base64 from above>
```

Pair with SPF (`v=spf1 a mx -all`) and DMARC
(`_dmarc`: `v=DMARC1; p=quarantine; rua=mailto:postmaster@family.neitsab.fr`).

## Tests

```sh
# sibling amalgame-crypto alongside
bash tests/run_tests.sh /path/to/amc
```

Round-trips sign → verify, and confirms body-tamper / header-tamper /
wrong-key are rejected (6/6).

## Out of scope (v0.1.0)

- `simple` canonicalization (relaxed/relaxed only); `l=` body-length
  limit; multiple signatures; signing a caller-chosen header set (signs
  From/To/Subject/Date when present); Ed25519 (`a=ed25519-sha256`);
  inbound verification against live DNS (the `Verify` here takes the key
  directly, for testing/local use).

## Dependencies

- [`amalgame-crypto`](https://github.com/amalgame-lang/amalgame-crypto) `>=0.8.0`

## License

Apache-2.0 — see `LICENSE` and `NOTICE.md`.
