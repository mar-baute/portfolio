*==============================================================*
* full_pipeline.do — ECO 333, Marcelo Baute
* One file, start to finish: raw CPS extract -> cleaned data
* -> Table 1 counts -> Table 3 descriptives -> Table 4 models.
* Input:  cps.dta (raw IPUMS-CPS extract)
* Output: cps_telework_clean.dta, full_pipeline.log
*==============================================================*

clear all
capture log close
log using full_pipeline.log, replace

*--------------------------------------------------------------*
* PART 1: Clean the data (Table 1 counts appear after each keep)
*--------------------------------------------------------------*
use "cps.dta", clear
count                                // Step 0: 475,160

keep if year >= 2023                 // telework question starts Oct 2022
count                                // Step 1: 374,625

keep if empstat == 10                // employed and at work (only they
count                                // Step 2: 171,750    get the question)

keep if inlist(telwrkpay, 1, 2)      // valid yes/no only (1 = Yes here)
count                                // Step 3: 171,456

keep if inrange(age, 25, 64)         // education completed by 25
count                                // Step 4: 138,170 = final sample

*--------------------------------------------------------------*
* PART 2: Build the variables
*--------------------------------------------------------------*

*--- Dependent variable ---*
gen byte wfh = (telwrkpay == 1)      // 1 = worked from home (Yes)

*--- Education in 4 groups (educat), HS or less omitted in regs ---*
gen byte educat = .
replace educat = 1 if educ <= 73                 // HS or less
replace educat = 2 if educ >= 80 & educ <= 110   // some college / associate
replace educat = 3 if educ == 111                // bachelor's
replace educat = 4 if educ >= 120 & educ < .     // advanced degree
label define educat 1 "HS or less" 2 "Some college" 3 "Bachelor's" 4 "Advanced degree"
label values educat educat

*--- Controls ---*
gen byte female   = (sex == 2)
gen byte black    = (race == 200)
gen byte hispanic = (hispan > 0 & hispan < 900)
gen byte in_metro = inlist(metro, 2, 3, 4)
replace uhrsworkt = . if uhrsworkt >= 997        // 997/999 = varies / NIU
* (union left out: asked of only 1/4 of the sample)

save "cps_telework_clean.dta", replace

*--------------------------------------------------------------*
* PART 3: Descriptive statistics (Table 3)
*--------------------------------------------------------------*
tabstat wfh age female black hispanic uhrsworkt in_metro ///
    [aw = wtfinl], stat(mean sd) format(%9.3f)
tabstat wfh age female black hispanic uhrsworkt in_metro ///
    [aw = wtfinl], by(educat) stat(mean sd) format(%9.3f)
tab educat                           // unweighted Ns for bottom row

*--------------------------------------------------------------*
* PART 4: Regressions (Table 4)
* Regression N = 131,096 (reg drops missing uhrsworkt)
*--------------------------------------------------------------*

*--- Model 1: demographics + state FE only (column 1) ---*
reg wfh i.educat age female black hispanic uhrsworkt in_metro ///
    i.statefip [pw = wtfinl], vce(robust)
testparm i.educat                    // expect F = 3,067.9

*--- Model 2: + occupation and industry FE (column 2) ---*
* NOTE: plain -reg- fails on Stata/BE here ("unable to allocate
* matrix"): the model needs ~810 dummy columns and BE caps
* matrices at 800. Use areg (built in), which absorbs the
* biggest dummy set (occupation) instead of building it:
areg wfh i.educat age female black hispanic uhrsworkt in_metro ///
    i.statefip i.ind [pw = wtfinl], absorb(occ2010) vce(robust)
testparm i.educat                    // expect F = 501.3

* Alternative (one-time install; absorbs all three FE sets):
* ssc install ftools
* ssc install reghdfe
* reghdfe wfh i.educat age female black hispanic uhrsworkt in_metro ///
*     [pw = wtfinl], absorb(statefip occ2010 ind) vce(robust) keepsingletons
* testparm i.educat

*--------------------------------------------------------------*
* Expected key results (should match Table 4 to rounding):
*
*                        Model 1          Model 2
*   some college         0.0841 (0.0029)  0.0306 (0.0026)
*   bachelor's           0.2637 (0.0034)  0.1114 (0.0035)
*   advanced             0.3049 (0.0042)  0.1657 (0.0049)
*   R-squared            0.128            0.333
*   N                    131,096          131,096
*
* If a number differs beyond rounding, stop and investigate.
*--------------------------------------------------------------*

*--------------------------------------------------------------*
* PART 5: Stability check (Table 5) — Model 2 by survey year
* Expected bachelor's coefficients: 2023 = 0.105, 2024 = 0.130,
* 2025 = 0.107, 2026 = 0.099 (advanced: 0.175, 0.185, 0.153, 0.148)
*--------------------------------------------------------------*
foreach y in 2023 2024 2025 2026 {
    display as text _n "===== Year `y' ====="
    areg wfh i.educat age female black hispanic uhrsworkt in_metro ///
        i.statefip i.ind [pw = wtfinl] if year == `y', ///
        absorb(occ2010) vce(robust)
}
*--------------------------------------------------------------*
* PART 6: Between-occupation variation in remote work
* (context for the within-job gap discussed in the Results)
* Expected: among the 225 occupations with 100+ workers,
* p25 = 0.034, p75 = 0.436 (IQR about 40 points), SD = 0.229
*--------------------------------------------------------------*
preserve
    drop if missing(uhrsworkt)          // match the regression sample
    bysort occ2010: gen occ_n = _N
    collapse (mean) occ_wfh = wfh (first) occ_n [aw = wtfinl], by(occ2010)
    keep if occ_n >= 100                // cells large enough to describe
    count                               // expect 225 occupations
    summarize occ_wfh, detail           // read p25, p50, p75, and SD
restore

* Note: estimates may differ from Table 5 in the third decimal
* because a few workers who are alone in an occupation cell
* (singletons) are treated slightly differently across software.
* Differences beyond ~0.002 warrant investigation.

log close
