# Third-party licenses

RowMetrics itself is licensed under the [Apache License 2.0](LICENSE).
Its store package (`.iq`) only contains its own code and resources: no third-party library is compiled in.
The watch fonts it uses are the system fonts of each watch and are not shipped with the app.

> Keep this list up to date when a tool or library is added, removed or upgraded.

## Build tools (not in the `.iq` package)

| Component | Version | License | Copyright / source |
|---|---|---|---|
| Garmin Connect IQ SDK (`monkeyc` compiler, Toybox API, simulator, device files) | 9.3.0 | Connect IQ SDK License Agreement (proprietary; not redistributed in this repository) | Garmin Ltd. — https://developer.garmin.com/connect-iq/sdk/ |
| connect-iq-sdk-manager-cli (CI only: downloads the SDK) | 0.8.4 | Apache-2.0 | Johan Lindell — https://github.com/lindell/connect-iq-sdk-manager-cli |

## Images

The logo (`rowmetrics-logo.png`), the launcher icon and the Store icons and images (`store/`) were made for this project and include no third-party artwork.
They are not covered by the Apache License: see *Names and logos* in [`NOTICE.md`](NOTICE.md).
