# demeter notebook on the JupyterHub 6.1.1 base image

Base image (new): Python 3.13.18, numpy 2.5.4, pandas 3.1.0, scipy 1.18.1, setuptools 84.2.1, requests 2.34.2.

## What changed in `Dockerfile`

- `ARG BASE_TAG=latest` before `FROM` - the shared build workflow passes `dev` for dev builds and `latest` for main builds.
- **Removed** `pip install "numpy==1.26.4"` and the `requests`/`urllib3`/`idna` re-install. They worked around conflicts on the old base. On the new base they are not needed for requests/urllib3/idna (already new enough), and the numpy pin conflicts with the base's pandas 3, scipy and contourpy (all need numpy 2).
- **`setuptools<82`**: demeter 2.0.1 does `import pkg_resources`, which setuptools removed in version 82 (base has 84), so `import demeter` failed with `ModuleNotFoundError`.
- **`pandas<3`**: demeter writes into arrays taken from DataFrames (`demeter_io/reader.py`, `read_base`), which are read-only under pandas 3:
  `ValueError: assignment destination is read-only`. pandas 2.3.3 works with numpy 2.5.
- **Temporary Patch of demeter's `change/expansion.py`**: `np.where(drawcells == 1)[0]` becomes `np.where(np.atleast_1d(drawcells == 1))[0]`. With numpy 2.1+ a 0-d array there raises
  `ValueError: Calling nonzero on 0d arrays is not allowed`. The old Dockerfile avoided this by pinning numpy 1.26.4. The build fails if the line is not found, so it is a reminder to
  remove the patch once demeter fixes it.


## Open issues

- [ ] **#1 (HIGH — fragile patch on unpinned repo): `sed` + `grep -q` patch in `Dockerfile` for `demeter/change/expansion.py` (NumPy 2.1+).** `demeter` calls `np.where(drawcells == 1)[0]`, which fails with `ValueError: Calling nonzero on 0d arrays is not allowed` under NumPy 2.1+. Because `demeter` is installed unpinned from GitHub, this `sed` + `grep -q` patch will break the build if upstream changes that line. Authors should fix this in `JGCRI/demeter` (`np.where(np.atleast_1d(drawcells == 1))[0]`) and remove the patch from `Dockerfile`.
- [ ] **Standalone pins (`setuptools<82`, `pandas<3`):** `demeter` 2.0.1 imports `pkg_resources` (removed in setuptools 82) and writes into read-only DataFrame arrays in `demeter_io/reader.py` (`read_base`, pandas 3). Neither pin had known advisories in the 2026-12-07 `pip-audit` check, though they downgrade the base image's packages (`pip check` is clean; other base packages requiring pandas 3 were not checked). Remove once fixed upstream.
- [ ] **demeter is installed from `git+https://github.com/JGCRI/demeter.git` unpinned.** Pin a commit or tag.
