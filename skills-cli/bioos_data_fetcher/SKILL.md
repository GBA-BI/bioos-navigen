---
name: bioos_data_fetcher
description: Download SRA runs, GEO datasets, public HTTP/HTTPS files, or CELLxGENE Census expression slices into a Bio-OS workspace. Use when users provide SRR/ERR/DRR or GSE accessions, URLs, Census dataset IDs, or tissue/disease/cell-type filters and want data staged in the cloud.
---

# Bio-OS Data Fetcher

Before running Bio-OS CLI commands, use `bioos_cli_locator` if the `bioos` command or authentication has not been verified.

## Operating Principle
This skill fetches biological datasets from external databases and deposits them into a Bio-OS workspace by running predefined WDL workflows on the Bio-OS platform.

CRITICAL: all real downloading must happen on Bio-OS through the bundled WDL workflows. Do not use local `wget`, `curl`, `prefetch`, `fasterq-dump`, or similar commands to download the analysis payload onto the agent machine.

## Supported Data Sources
- `SRA`: accessions starting with `SRR`, `ERR`, or `DRR`
- `GEO`: accessions starting with `GSE`
- `HTTP/HTTPS`: one or more public URLs, optionally described by a TSV manifest
- `CELLxGENE Census`: dataset IDs or resolved tissue/disease/cell-type filters; exports raw-count H5AD

If the request targets anything else, explicitly say this skill does not support it and switch to another strategy or ask the user for clarification.

## Bundled WDL Scripts
- `scripts/download_sra.wdl`
- `scripts/download_gse_data.wdl`
- `scripts/download_http_files.wdl`
- `scripts/download_cellxgene.wdl`

## CELLxGENE Input Contract

Use `scripts/download_cellxgene.wdl` with `tests/download_cellxgene.inputs.json` for a filter example or `tests/download_cellxgene.dataset.inputs.json` for a dataset-ID example.

- Supply at least one of `dataset_id`, `tissue_general`, `disease` or `cell_type` under `CellxgeneDownloadByFilters`. These fields take arrays of exact values. Resolve dataset IDs or metadata labels as needed.
- The default query uses human primary cells. Override `census_version`, `organism` or `primary_only` when the request calls for it.
- Collect `raw_counts_h5ad`, `resolved_query`, `query_metadata`, `dataset_manifest`, `preflight` and `log`. Verify that `query_metadata.status` is `ok` before reporting success.

The WDL automatically serializes the input fields and calls `build_census_query.py` from the runtime image. The helper validates the filters and writes `resolved-query.json` for the Census downloader. Submit the WDL using either input template above. The repository copy at `scripts/build_census_query.py` is available for local debugging with `python3 scripts/build_census_query.py --fields fields.json --output resolved-query.json` from the skill directory. For local use, strip the `CellxgeneDownloadByFilters.` prefix from keys in the example input JSON. Choose an output file that does not already exist.

## HTTP/HTTPS Input Contract

Use either or both inputs:

- `DownloadHTTPFiles.urls`: public URLs whose output names can be inferred from their paths.
- `DownloadHTTPFiles.manifest`: an optional TSV with `url`, `file_name`, and `sha256` columns. Use `-` when the checksum is unknown.

The manifest must use a unique, simple `file_name` for every row. Example:

```tsv
url	file_name	sha256
https://example.org/data/matrix.h5ad	matrix.h5ad	-
```

## Execution Workflow

### 1. Identify the data source and WDL path
- `SRA` data: use `scripts/download_sra.wdl`
- `GEO` data: use `scripts/download_gse_data.wdl`
- Public HTTP/HTTPS data: use `scripts/download_http_files.wdl`
- Census expression slices: use `scripts/download_cellxgene.wdl`; follow the CELLxGENE input contract above

### 2. Hand off platform execution
This skill does not prepare `inputs.json`, import workflows, or submit runs by itself.

Instead, do all of the following:
- State the resolved local WDL path.
- State the exact accession IDs, URLs, or manifest that must be passed into the workflow.
- For Census, provide the resolved metadata filters and the selected input template. The WDL generates its query JSON.
- Explicitly declare that the `bioos_platform_operator` skill is required to finish the run with Bio-OS CLI workflow commands.

If multiple IDs must be processed independently, tell the operator to use a batch `inputs.json` array of objects.
