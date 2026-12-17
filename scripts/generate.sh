#!/bin/sh
set -eu

spec=${OPENAPI_SPEC:-https://api.stadiamaps.com/openapi.yaml}
openapi-generator generate -i "$spec" -g swift5 --strict-spec=true \
    -p projectName=StadiaMaps -p useSPMFileStructure=true -p responseAs=AsyncAwait \
    -p disallowAdditionalPropertiesIfNotPresent=false \
    --schema-mappings edgeLevelRange=EdgeLevelRange

# The response enums have no id. See Generator workarounds in DEVELOPING.md.
for model in Route200Response MapMatch200Response; do
    perl -0777 -pi -e 's/^\@available\([^\n]*\)\nextension (Route|MapMatch)200Response: Identifiable \{\}\n//m' \
        "Sources/StadiaMaps/Models/$model.swift"
done

swiftformat Sources/StadiaMaps
