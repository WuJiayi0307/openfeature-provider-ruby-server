# FeatBit OpenFeature Ruby Provider design

## Repository boundary

This repository contains only the OpenFeature adapter. The FeatBit Ruby Server SDK remains independently usable and owns all FeatBit protocol and runtime behavior.

## Files

- `context_converter.rb`: converts `OpenFeature::SDK::EvaluationContext` to `FeatBit::User` without mutating the source context.
- `details_converter.rb`: converts `FeatBit::EvaluationDetail` to OpenFeature `ResolutionDetails`, including reason, error code, variant, and flag metadata.
- `provider.rb`: implements the official Ruby Provider duck, lifecycle, typed resolution methods, events, tracking, and shutdown.

## Capability dependency

The Provider requires the core SDK to expose:

- typed value plus variation ID and reason;
- a status provider with thread-safe listeners;
- flag configuration change listeners;
- tracking with numeric value and properties;
- idempotent flush/close and safe public error boundaries.

Those capabilities are implemented in `featbit-ruby-sdk` rather than duplicated here.

## Status and error behavior

`init` waits for the FeatBit client to become ready and reports `PROVIDER_NOT_READY` through the official OpenFeature initialization error path. After initialization, interrupted streaming becomes `STALE`, recovery becomes `READY`, fatal synchronization failure becomes `ERROR`, and flag changes carry the affected key. Resolution methods always return `ResolutionDetails`; unexpected errors become `GENERAL` with the caller's default value.

## Compatibility

The implementation targets `openfeature-sdk ~> 0.6`, specification badge v0.8.0, and Ruby 3.4+, matching the official SDK's current support policy. Tests call the Provider directly and through `OpenFeature::SDK.set_provider_and_wait` and `OpenFeature::SDK.build_client`.

