# Demeter notebook on the JupyterHub 6.1.1 base image

**New base image packages:** Python 3.13.18, NumPy 2.5.4, pandas 3.1.0, SciPy 1.18.1, setuptools 84.2.1, and requests 2.34.2.

## What changed in the `Dockerfile`

- Added `ARG BASE_TAG=latest` before `FROM`. The shared build workflow passes `dev` for development builds and `latest` for main builds.
- Removed `pip install "numpy==1.26.4"` and the `requestsurllib3idna` reinstall. These were workarounds for conflicts on the old base image. They are no longer needed for requests/urllib3/idna, and the NumPy pin conflicts with the base image's pandas 3, SciPy, and contourpy, which require NumPy 2.
- Added a `setuptools<82` pin. Demeter 2.0.1 imports `pkg_resources`, which setuptools removed in version 82. With the base image's setuptools 84, `import demeter` fails with `ModuleNotFoundError`.
- Added a `pandas<3` pin. In pandas 3, arrays obtained from DataFrames in `demeter_io/reader.py` (`read_base`) are read-only, causing `ValueError: assignment destination is read-only`. Pandas 2.3.3 works with NumPy 2.5.
- Added a **temporary patch** to Demeter's `change/expansion.py`:  
  `np.where(drawcells == 1)[0]` is replaced with `np.where(np.atleast_1d(drawcells == 1))[0]`.

  With NumPy 2.1 and later, calling `np.where` this way on a 0-D array raises `ValueError: Calling nonzero on 0d arrays is not allowed`. The old Dockerfile avoided this by pinning NumPy 1.26.4.

  The Dockerfile applies this workaround to the code it clones during the build. **Please make the change in the Demeter source repository (`JGCRI/demeter`) instead.** Once the source is fixed, remove the temporary patch from this Dockerfile. The build is set to fail if it cannot find the expected line, as a reminder to remove the patch when it is no longer needed.

## Actions needed in `JGCRI/demeter`

- [ ] In `change/expansion.py`, replace `np.where(drawcells == 1)[0]` with `np.where(np.atleast_1d(drawcells == 1))[0]`. This is the permanent fix for the NumPy 2.1+ compatibility issue. After the fix is available upstream, remove the temporary find-and-replace patch from this repository's `Dockerfile`.
- [ ] Address the compatibility issues behind the `setuptools<82` and `pandas<3` pins:
  - Demeter 2.0.1 imports `pkg_resources`, which was removed in setuptools 82.
  - `demeter_io/reader.py` (`read_base`) writes into arrays from DataFrames, which are read-only under pandas 3.

  Remove these pins once Demeter is compatible with newer setuptools and pandas versions. Neither pin had known advisories in the `pip-audit` check on 2026-12-07. The pins do downgrade packages from the base image; `pip check` is clean, but other base packages that require pandas 3 have not been checked.
- [ ] Pin the Demeter dependency to a commit or tag. It is currently installed unpinned from `git+https://github.com/JGCRI/demeter.git`.
