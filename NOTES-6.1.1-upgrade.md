# demeter notebook on the JupyterHub 6.1.1 base image

Date: 2026-12-01. Branch `emudhra-ca-update-v2`. Base: `msdlive-platform` `jupyter/base-jupyter-notebook`
(see `NOTES-6.1.1-upgrade.md` there and in `jupyter-notebook-rgcam`). Only `Dockerfile` changed; the notebook, config and `docker-compose.yml` are untouched.

Base image (new): Python 3.13.18, numpy 2.5.4, pandas 3.1.0, scipy 1.18.1, setuptools 84.2.1, requests 2.34.2.

## What changed in `Dockerfile`

- `ARG BASE_TAG=latest` before `FROM` (same pattern as rgcam; the shared build workflow passes `dev` for dev builds).
- **Removed** `pip install "numpy==1.26.4"` and the `requests`/`urllib3`/`idna` re-install. They worked around conflicts on the old base. On the new base they are not needed
  for requests/urllib3/idna (already new enough), and the numpy pin conflicts with the base's pandas 3, scipy and contourpy (all need numpy 2).
- **`setuptools<82`**: demeter 2.0.1 does `import pkg_resources`, which setuptools removed in version 82 (base has 84), so `import demeter` failed with `ModuleNotFoundError`.
- **`pandas<3`**: demeter writes into arrays taken from DataFrames (`demeter_io/reader.py`, `read_base`), which are read-only under pandas 3:
  `ValueError: assignment destination is read-only`. pandas 2.3.3 works with numpy 2.5.
- **Patch of demeter's `change/expansion.py`**: `np.where(drawcells == 1)[0]` becomes `np.where(np.atleast_1d(drawcells == 1))[0]`. With numpy 2.1+ a 0-d array there raises
  `ValueError: Calling nonzero on 0d arrays is not allowed`. The old Dockerfile avoided this by pinning numpy 1.26.4. The build fails if the line is not found, so it is a reminder to
  remove the patch once demeter fixes it.

## Data path

Nothing to change: the notebook already reads `DATA_DIR` (falls back to downloading the data if it is not set) and `docker-compose.yml` already mounts `./data:/home/jovyan/data`
with `DATA_DIR=/home/jovyan/data`. The data is used read-only; outputs go to a `run_<timestamp>` folder in the home directory.

## eMudhra

Demeter's own dependencies have no pins that matter for the advisory (`requests>=2.20.0`, no upper bounds). Python, pip, certifi and requests come from the base image.
The old Dockerfile's `requests`/`urllib3`/`idna` overrides were removed, so the base's versions are used (requests 2.34.2, urllib3 2.8.0, idna 3.20).

## Open issues

- [ ] **demeter is installed from `git+https://github.com/JGCRI/demeter.git` unpinned.** The three fixes above depend on demeter 2.0.1's current code. Pin a commit or tag (not done).
- [ ] **Tell the demeter authors** about three incompatibilities with current dependencies: `pkg_resources` (setuptools 82+), pandas 3 read-only arrays in `read_base`, and `np.where` on a 0-d array
      (numpy 2.1+). Once fixed upstream, the `setuptools<82` and `pandas<3` pins and the `expansion.py` patch can go.
- [ ] `setuptools<82` and `pandas<3` downgrade the base's packages. `pip check` is clean, but other packages in the base that need pandas 3 were not checked.
- [ ] The notebook was run headless locally with the data mounted read-only at `/home/jovyan/data` and `DATA_DIR` set, as on AWS. Not tested on AWS.
