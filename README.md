# Benchmark: d_lP cutoff radius from the most diffuse AO of all kinds (CP2K, RI-RS with k-points)

This repository holds all inputs, outputs and scripts of the benchmark for the CP2K pull request that corrects the cutoff radius of the three-centre quantity d_lP in RI-RS (real-space resolution of the identity) RPA and GW calculations with k-points.

## The error and the correction

RI-RS expands the AO products f_l at every grid point r_l in RI functions by a least-squares fit D Z = d. The right-hand side is d_lP(T) = (f_l | v | φ_P,T), with v the truncated (erfc-attenuated) RI metric of range r_c and φ_P,T an RI function in cell T. d_lP is set to zero when the distance between r_l and the RI atom exceeds

R_cut = r_c + sqrt(ln(1/EPS_FILTER) (1/α_AO + 2/α_RI)),

and the same R_cut decides which cells T are included. R_cut is computed for every RI atom in `compute_d_lP_cutoffs` (`src/ri_rs_kp_compute_d_lP_numeric.F`) and is used by the analytic and the numerical d_lP.

In the current CP2K master α_AO is the smallest AO exponent of the RI atom's own kind. The AO products f_l, however, contain the AOs of all atoms near r_l. In a crystal with one diffuse and one compact element the cutoff of the compact element's RI functions is therefore far too small. Example LiF with the ccGRB-T basis: Li has a p function with α = 0.0205 bohr⁻², the smallest exponent of F is 0.225 bohr⁻². R_cut of the F RI functions is 27.0 bohr (14.3 Å) in the current CP2K master and 45.6 bohr (24.1 Å) with the pull request; R_cut of the Li RI functions is 56.7 bohr in both. The missing contributions make d inconsistent with D, and the nearly singular fit (diffuse Li AOs in a 2.8 Å cell) amplifies this error enormously.

With the pull request α_AO is the smallest AO exponent of all kinds, taken from the existing routine `ao_exponent_range` (one source line changed). Only systems with several kinds whose smallest AO exponents differ give different results. Gamma-only and molecular RI-RS are not affected: there the fit on a local sphere uses exact three-centre integrals on the same grid points as D.

## Contents

- `inputs/`: the 25 CP2K inputs of the test set.
- `master/`: outputs of the current CP2K master.
- `fix/`: outputs of the same code with the pull request.
- `run_lane.sbatch`: Slurm script that runs the inputs one after the other.
- `extract_table.py`: reads the energies, gaps and wall times from the outputs and writes the table.
- `table_all_test_cases.md`: the table of all test cases (E^EXX and E_c^RPA in Ha for the RPA inputs, indirect and direct G0W0 gap in eV for the GW inputs, wall times).

## Test set

The test set was fixed before the runs and no input was removed: 25 RPA and G0W0 inputs with k-points (Si, SiC, MgO, CaO, LiF, hBN, MoS₂ bulk and monolayer, anatase TiO₂). File names start with `rpa_` or `gw_`, followed by the material and the k mesh: `o5` = 5x5x5, `o7` = 7x7x7, `s4` = 4x4x4, `s6` and `g6` = 6x6x6, `o5_5_1` = 5x5x1; `ef10` and `ef12` mark inputs with EPS_FILTER 1e-10 and 1e-12. All settings are in the inputs.

## How the runs were done

All 25 inputs were run twice on the Otus cluster (PC2, Paderborn) with 8 MPI ranks x 8 OpenMP threads: once with the current CP2K master and once with the same code plus the pull request. Both binaries were built in the same way; the one changed source line is the only difference.

## Results

LiF, RPA:

| Quantity | k mesh | Current CP2K master | With the pull request |
|---|---|---|---|
| E^EXX (Ha) | 5x5x5 | -7.1215 | -6.2610 |
| E^EXX (Ha) | 7x7x7 | -6.9137 | -6.2603 |
| E_c^RPA (Ha) | 5x5x5 | -1219.11 | -0.669 |
| E_c^RPA (Ha) | 7x7x7 | -918.58 | -0.997 |

- E^EXX of LiF becomes correct: an independent reference with much tighter d_lP settings (4x4x4 k mesh) gives -6.2585 Ha.
- E_c^RPA of LiF is still NOT converged with the pull request: the two k meshes differ by 0.33 Ha, and the accurate value is about -0.46 Ha (4x4x4 k mesh). The remaining error comes from the absolute screening threshold 1e-3·EPS_FILTER inside d_lP. This is a separate issue and is not changed by the pull request.
- The G0W0 gap of LiF changes from 14.286 eV to 14.276 eV.
- The six Si inputs (one kind) give identical numbers.
- In the other 16 inputs E^EXX changes by at most 4·10⁻⁸ Ha and E_c^RPA by at most 4·10⁻⁵ Ha (largest for SiC and CaO); the G0W0 gaps change by at most 3 meV (MgO, in both directions, which is the run-to-run noise).
- Wall times agree within 5 % (within 1 s for runs shorter than 20 s), except CaO (+12 %) and the LiF RPA runs (+24 % and +16 %), where the larger cutoff adds work.

All numbers are in [table_all_test_cases.md](table_all_test_cases.md).
