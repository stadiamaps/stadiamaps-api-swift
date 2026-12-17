# Development Guide

## Running integration tests locally

You will need an API key with access to all features to run integration tests.
You can set this via the env variable
`STADIA_API_KEY` in the test plan (in Xcode) or on your shell when running `swift test`.

## Regenerating the code

Run the following shell script. Then check your git diff.
It will probably overwrite a few things we don't want it to, so be careful.
 
Use the latest OpenAPI Generator and SwiftFormat.
`OPENAPI_SPEC` is a file path or URL pointing to the full OpenAPI document.
If unset or empty,  defaults to `https://api.stadiamaps.com/openapi.yaml`.

```shell
OPENAPI_SPEC=/path/to/merged/openapi.yaml ./scripts/generate.sh
```

Review the diff, including deletions in `.openapi-generator/FILES`.
The generator overwrites files in place but leaves obsolete files on disk.
Delete obsolete generated sources and document public API changes in
`CHANGELOG.md`. Run `swift test --filter ModelTests` to check the models offline.

### Generator workarounds

These workarounds are required as of OpenAPI Generator 7.28.0 (`swift5`).
Revisit them when upgrading.

#### Floor ranges in Trace Attributes and Nearest Roads

The generator produces invalid Swift for `edgeLevelRange` in both `TraceEdge`
and `LocateEdgeInfoLevelsInner`. The generation script maps this schema to a
hand-written `EdgeLevelRange` type that encodes and decodes a JSON array of
exactly two numbers.

#### Route and map-match response enums

The generator incorrectly adds `Identifiable` conformance to `Route200Response`
and `MapMatch200Response`, neither of which has an `id` property. The generation
script removes these extensions.

## Tagging a release

SPM releases are just tags. Publish a GitHub release for completeness.

DocC documentation is automatically built and hosted by the Swift Package Index
after each tagged release. No manual steps are needed. The documentation will be
available at https://swiftpackageindex.com/stadiamaps/stadiamaps-api-swift/documentation/stadiamaps.
