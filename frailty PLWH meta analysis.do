version 18.0
clear all
set more off
set level 95
set linesize 110

* Frailty and psychosocial factors among older people living with HIV.
* Run with an optional output directory, for example:
* do "Frailty meta-analysis with Branas.do" "branas_results"
*
* Prevalence: Freeman-Tukey double arcsine and DerSimonian-Laird (DL).
* Depression: three separate exploratory DL analyses from revised Table S4.
* Other psychosocial factors are synthesized narratively.

args output_dir
if `"`output_dir'"' == "" local output_dir "branas_results"
capture mkdir `"`output_dir'"'
local figure_dir `"`output_dir'/Figures"'
local analysis_dir `"`output_dir'/Analysis"'
capture mkdir `"`figure_dir'"'
capture mkdir `"`analysis_dir'"'
capture log close frailty_meta
log using `"`analysis_dir'/Frailty meta-analysis with Branas.log"', name(frailty_meta) text replace

foreach package in metaprop metan {
    capture which `package'
    if _rc {
        display as error "Required command missing: `package'. Install with ssc install `package'."
        log close frailty_meta
        exit 199
    }
    which `package'
}

* 1. Table 1 study data
* overlap = 1 marks a report replaced by another report of the same cohort.
* Retained cohort reports: Apornpong (HIV-NAT), Kelly (A5322), Felker (VISAGE).
* For Felker, Table 1 gives the n=509 prevalence sample. Table 2 gives the
* n=507 depression-by-frailty sample used in Pool 3.
* Meireles: baseline HIV group with available frailty status, 38 + 357 = 395.
* Iskakova: 13/100 meets 3-5 criteria. The reported 2-5 group does not
* identify everyone who met 1-2 criteria, so prefrail is missing.
* Use Allavena's 2023 issue year as in revised Table S4.
* Branas: 117 participants, 18 frail and 61 pre-frail (doi:10.1093/ageing/afx013).
* Male proportion exceeds 50% (Yamada et al. 2022, Table 1, 19.7% female).
* AHRQ 5/11 (moderate). The study is outside the high-quality subset.
input str30 study int(frail total prefrail year) byte(age55 male50) str8 design str15 region byte(highq overlap)
"Zhan 2026"             114   665    .  2026  1 1 "CS"     "Asia"           1 0
"Echeverria 2026"        66   588    .  2026  1 1 "CS"     "Europe"         1 0
"Nakamura 2026"          28   325  227  2026  1 1 "CS"     "Asia"           1 0
"Iskakova 2026"          13   100    .  2026  0 1 "CS"     "Asia"           0 0
"Apornpong 2026"         13   324  153  2026  0 1 "Cohort" "Asia"           1 0
"Mbabazi 2026"           56   371  168  2026  1 1 "CS"     "Africa"         1 0
"Contreras Macías 2025" 114   729  353  2025  0 1 "CS"     "Europe"         0 0
"Ruderman 2025"          48   574  266  2025  0 1 "CS"     "North America"  1 0
"Manyara 2025"            8   223  137  2025  0 0 "CS"     "Africa"         1 0
"Sharma 2025"           133  1001  456  2025  0 0 "CS"     "North America"  1 0
"Wiechmann 2024"         91   670  340  2024  1 1 "CS"     "South America"  1 0
"Zhabokritsky 2024"      73   439  274  2024  1 1 "CS"     "North America"  1 0
"Doctor 2023"           126   699    .  2023  1 1 "CS"     "Europe"         0 0
"Meireles 2023"          38   395    .  2023  1 1 "Cohort" "North America"  1 0
"Allavena 2023"          64   474  300  2023  1 1 "Cohort" "Europe"         1 0
"Sangarlangkarn 2022"    28   324  176  2022  . 1 "CS"     "Asia"           0 1
"Araujo 2021"            12   197  100  2021  0 1 "CS"     "South America"  0 0
"Lellouche 2021"         11   192  110  2021  1 1 "CS"     "Europe"         1 0
"Felker 2021"            41   509  297  2021  1 1 "CS"     "Europe"         1 0
"Kelly 2019"             62  1016  390  2019  0 1 "Cohort" "North America"  1 0
"Hawkins 2018"           32   199   97  2018  1 1 "CS"     "North America"  1 0
"Paul 2018"              21   122   54  2018  1 1 "CS"     "North America"  0 0
"Petit 2018"             32   502  291  2018  1 1 "CS"     "Europe"         1 1
"Tassiopoulos 2017"      59   967  373  2017  0 1 "Cohort" "North America"  1 1
"Ding 2017"              21   345   97  2017  0 1 "CS"     "Asia"           1 0
"Brañas 2017"            18   117   61  2017  1 1 "CS"     "Europe"         0 0
end

isid study
assert _N == 26
assert !missing(total) & total > 0 & inlist(overlap, 0, 1)
assert inrange(frail, 0, total) if !missing(frail)
assert inrange(prefrail, 0, total) if !missing(prefrail)
assert frail + prefrail <= total if !missing(frail, prefrail)
assert frail == 38 & total == 395 if study == "Meireles 2023"
assert frail == 13 & total == 100 & missing(prefrail) if study == "Iskakova 2026"

generate byte use_frail = overlap == 0 & !missing(frail)
generate byte use_prefrail = overlap == 0 & !missing(prefrail)
quietly count if use_frail
assert r(N) == 23
quietly count if use_prefrail
assert r(N) == 18

generate int negyear = -year
* Original manuscript cutoffs: publication year >2020 and sample size >=200.
generate byte yr20 = year > 2020 if !missing(year)
generate byte size200 = total >= 200 if !missing(total)
label define age_group 0 "<55" 1 ">=55"
label define male_group 0 "<=50%" 1 ">50%"
label define year_group 0 "<=2020" 1 ">2020"
label define size_group 0 "<200" 1 ">=200"
label values age55 age_group
label values male50 male_group
label values yr20 year_group
label values size200 size_group

* 2-3. Main prevalence forests (Figures 2 and 3).
* Fit the existing model on proportions. Convert estimates and CIs to
* percentages only in the temporary dataset passed to forestplot.
foreach outcome in frail prefrail {
    preserve
    keep if use_`outcome'
    sort negyear study
    metaprop `outcome' total, random ftt nograph nowarning label(namevar=study)

    local k_`outcome' = r(df) + 1
    local p_`outcome' = r(ES)
    local lo_`outcome' = r(ci_low)
    local hi_`outcome' = r(ci_upp)
    local q = r(het)
    local qp_`outcome' = r(p_het)
    local tau2_`outcome' = r(tau2)
    local df_`outcome' = r(df)
    local i2_`outcome' = 100 * max(0, (`q' - r(df)) / `q')
    local p_q = r(p_het)
    local i2 : display %5.2f (100 * max(0, (`q' - r(df)) / `q'))
    local formatted_p : display %5.3f `p_q'
    local p_label "p = `formatted_p'"
    if `p_q' < .001 local p_label "p < 0.001"

    local expected = cond("`outcome'" == "frail", 23, 18)
    assert _N == `expected' & `k_`outcome'' == `expected'
    assert !missing(`q', `p_q')
    assert !missing(_ES, _LCI, _UCI, _WT)
    label variable _WT "Weight (%)"
    format _WT %6.2f

    generate double prevalence = 100 * _ES
    generate double lower_ci = 100 * _LCI
    generate double upper_ci = 100 * _UCI
    generate byte plot_row = 1
    generate str80 plot_label = study
    label variable plot_label "Study"
    format plot_label %-40s

    quietly set obs `=`expected' + 1'
    quietly replace prevalence = 100 * `p_`outcome'' in l
    quietly replace lower_ci = 100 * `lo_`outcome'' in l
    quietly replace upper_ci = 100 * `hi_`outcome'' in l
    quietly replace _WT = 100 in l
    quietly replace plot_row = 5 in l
    quietly replace plot_label = "Overall (I{sup:2} = `i2'%, `p_label')" in l

    local axis_title "Frailty prevalence (%)"
    local axis_ticks "0(10)50"
    local graph_file "Fig.2.pdf"
    if "`outcome'" == "prefrail" {
        local axis_title "Pre-frailty prevalence (%)"
        local axis_ticks "0(20)100"
        local graph_file "Fig.3.pdf"
    }

    forestplot prevalence lower_ci upper_ci, labels(plot_label) use(plot_row) wgt(_WT) ///
        nonull xlabel(`axis_ticks') effect("Prevalence (%)") dp(2) noadjust ///
        xtitle("`axis_title'", size(medsmall)) scheme(s1mono) xsize(8) ysize(7) plotregion(style(none)) ///
        graphregion(color(white))
    graph export `"`figure_dir'/`graph_file'"', as(pdf) replace
    restore
}

* Subgroup tests, prediction intervals, Egger tests, and sensitivity analyses.
* All strata are defined as in Tables 2 and 3. The subgroup test compares
* random-effects estimates on the Freeman-Tukey scale.
foreach outcome in frail prefrail {
    preserve
    keep if use_`outcome'
    quietly summarize total
    local patients = r(sum)
    quietly summarize `outcome'
    local events = r(sum)
    generate double raw_prop = `outcome' / total
    generate double raw_se = sqrt(raw_prop * (1 - raw_prop) / total)
    quietly summarize raw_prop
    local raw_min = r(min)
    local raw_max = r(max)
    assert raw_se > 0 & !missing(raw_se)
    meta esize `outcome' total, esize(ftukeyprop) random(dlaird) studylabel(study)

    display as result "PREVALENCE|`outcome'"
    meta summarize, random(dlaird) predinterval(95) transform(invftukey) cformat(%9.6f) nostudies
    display as result "PREVALENCE_DATA|`outcome'|`k_`outcome''|`patients'|`events'" ///
        "|" %12.10f `p_`outcome'' "|" %12.10f `lo_`outcome'' "|" %12.10f `hi_`outcome'' ///
        "|" %12.10f r(pi_lb) "|" %12.10f r(pi_ub) "|" %12.10f `tau2_`outcome'' ///
        "|" %12.8f `i2_`outcome'' "|" %12.8g `qp_`outcome'' ///
        "|" %12.10f `raw_min' "|" %12.10f `raw_max'

    foreach subgroup in age55 male50 yr20 design region size200 {
        display as result "SUBGROUP|`outcome'|`subgroup'"
        meta summarize if !missing(`subgroup'), random(dlaird) subgroup(`subgroup') ///
            transform(invftukey) cformat(%9.6f) nostudies
        matrix subgroup_stats = r(hetgroup)
        local n_groups = r(df_Q_b) + 1
        display as result "BETWEEN|`outcome'|`subgroup'|" ///
            %12.8f r(Q_b) "|" %2.0f r(df_Q_b) "|" %12.10f r(p_Q_b)
        forvalues group_index = 1/`n_groups' {
            display as result "WITHIN|`outcome'|`subgroup'|`group_index'|" ///
                %4.0f (subgroup_stats[`group_index', 1] + 1) "|" ///
                %12.8g subgroup_stats[`group_index', 3] "|" ///
                %12.8f subgroup_stats[`group_index', 5]
        }
    }

    display as result "HIGH_QUALITY|`outcome'"
    meta summarize if highq == 1, transform(invftukey) cformat(%9.6f) nostudies

    display as result "LEAVE_ONE_OUT|`outcome'"
    meta summarize, leaveoneout transform(invftukey) cformat(%9.6f)

    display as result "EGGER_TRANSFORMED|`outcome'"
    meta bias, egger
    display as result "EGGER_P|`outcome'|transformed|" %12.10f r(p)
    local outcome_word "Frailty"
    local funnel_file "Supplementary Figure 1.pdf"
    if "`outcome'" == "prefrail" {
        local outcome_word "Pre-frailty"
        local funnel_file "Supplementary Figure 2.pdf"
    }
    meta funnelplot, random(dlaird) metric(se) scheme(s1mono) ///
        graphregion(color(white)) xtitle("`outcome_word' prevalence (Freeman-Tukey scale)") ///
        ytitle("Standard error")
    graph export `"`figure_dir'/`funnel_file'"', as(pdf) replace

    display as result "EGGER_RAW|`outcome'"
    meta clear
    quietly meta set raw_prop raw_se, random(dlaird) studylabel(study)
    meta bias, egger
    display as result "EGGER_P|`outcome'|raw|" %12.10f r(p)
    restore
}

* 7. Figure 4. Separate exploratory depression analyses from revised S4.
* Pool 1: adjusted OR per 1 SD, 3-5 frailty criteria vs 0-2.
* Pool 2: crude screening-positive vs screening-negative OR, 3-5 vs 0-2.
* Pool 3: crude screening-positive vs screening-negative OR, 1-5 vs 0.
* Pool 1 uses per-point aORs and SDs from S4. Zhan's original coefficient
* and SE take precedence over reconstructing them from the rounded aOR/CI.
* Nakamura's SD is stored before rounding (IQR 5 divided by 1.349).
* Pool 2 and 3 use the S4 cross-tabulations for Ding (adapted Zung >=20),
* Nakamura (PHQ-9 >=10), and Felker (mini-GDS >=1).
* Ding contributes to both crude pools, as shown by the two sets of S4 counts.
* Branas contributes the published crude OR 5.26 (1.83-15.10) to Pool 2.
* The Results identify S-GDS >6 as depressive symptoms (P=0.002), matching
* Table 1's univariate test. Table 1 shows <6 in the row label. We use the
* direction described in the Results and rerun Pool 2 without the study.
* Screening cutoffs and the outcome cutoffs are recorded separately here.
clear
input byte pool str20 study double(or_point ll_point ul_point sd source_beta source_se) ///
    int(case_pos case_neg ref_pos ref_neg)
1 "Zhan 2026"      1.11 1.04 1.19 5.456029601 .104 .034   .   .   .   .
1 "Nakamura 2026"  1.12 1.04 1.21 3.706449222 .    .      .   .   .   .
1 "Paul 2018"      1.26 1.05 1.51 2.32        .    .      .   .   .   .
2 "Brañas 2017"    5.26 1.83 15.10 .          .    .      .   .   .   .
2 "Ding 2017"      .    .    .    .           .    .     13   8  80 244
2 "Nakamura 2026"  .    .    .    .           .    .     11  15  20 273
3 "Ding 2017"      .    .    .    .           .    .     59  59  34 193
3 "Felker 2021"    .    .    .    .           .    .    148 190  50 119
3 "Nakamura 2026"  .    .    .    .           .    .     31 219   0  69
end

isid pool study
assert _N == 9
assert !missing(or_point, ll_point, ul_point, sd) & ///
    0 < ll_point & ll_point <= or_point & or_point <= ul_point & sd > 0 if pool == 1
assert !missing(case_pos, case_neg, ref_pos, ref_neg) & ///
    min(case_pos, case_neg, ref_pos, ref_neg) >= 0 if inlist(pool, 2, 3) & missing(or_point)
assert !missing(ll_point, ul_point) & 0 < ll_point & ///
    ll_point <= or_point & or_point <= ul_point if pool == 2 & !missing(or_point)
assert missing(source_beta) == missing(source_se) if pool == 1
assert source_se > 0 if !missing(source_se)

generate double log_or = ln(or_point) * sd if pool == 1
generate double log_se = (ln(ul_point) - ln(ll_point)) * sd / (2 * invnormal(.975)) if pool == 1
replace log_or = source_beta * sd if pool == 1 & !missing(source_beta)
replace log_se = source_se * sd if pool == 1 & !missing(source_se)

* Add 0.5 to all four cells of a table containing a zero cell.
generate double correction = 0.5 * (min(case_pos, case_neg, ref_pos, ref_neg) == 0) if pool > 1 & missing(or_point)
assert correction == 0.5 if pool == 3 & study == "Nakamura 2026"
assert correction == 0 if pool > 1 & missing(or_point) & !(pool == 3 & study == "Nakamura 2026")
replace log_or = ln((case_pos + correction) * (ref_neg + correction) / ///
    ((case_neg + correction) * (ref_pos + correction))) if pool > 1 & missing(or_point)
replace log_se = sqrt(1 / (case_pos + correction) + 1 / (case_neg + correction) + ///
    1 / (ref_pos + correction) + 1 / (ref_neg + correction)) if pool > 1 & missing(or_point)
replace log_or = ln(or_point) if pool == 2 & !missing(or_point)
replace log_se = (ln(ul_point) - ln(ll_point)) / (2 * invnormal(.975)) if pool == 2 & !missing(or_point)
assert !missing(log_or, log_se) & log_se > 0

label define pool_label 1 "Pool 1" 2 "Pool 2" 3 "Pool 3"
label values pool pool_label
generate double log_lci = log_or - invnormal(.975)*log_se
generate double log_uci = log_or + invnormal(.975)*log_se
replace log_lci = ln(ll_point) if pool == 2 & !missing(or_point)
replace log_uci = ln(ul_point) if pool == 2 & !missing(or_point)
metan log_or log_lci log_uci, random by(pool) nooverall nobetween eform nowarning ///
    label(namevar=study) effect("Odds ratio") ///
    forestplot(xlabel(.1 1 2 5 10 20) dp(2) plotregion(style(none)) ///
        xtitle("Odds ratio (log scale)", size(medsmall)) graphregion(color(white)))
graph export `"`figure_dir'/Fig.4.pdf"', as(pdf) replace

* Pool estimates and sensitivity analyses.
meta set log_or log_se, studylabel(study)
foreach group in 1 2 3 {
    quietly count if pool == `group'
    local expected = 3
    assert r(N) == `expected'

    meta summarize if pool == `group', random(dlaird) eform
    assert r(N) == `expected'
    display as result "Pool `group' (DL): k=" r(N) ", OR=" %6.3f exp(r(theta)) ///
        " (95% CI " %6.3f exp(r(ci_lb)) " to " %6.3f exp(r(ci_ub)) "), I2=" %6.2f r(I2) "%"

    * Check how wider small-sample intervals affect each exploratory pool.
    meta summarize if pool == `group', random(reml) se(khartung, truncated) eform
    display as result "Pool `group' (REML, truncated Knapp-Hartung): OR=" %6.3f exp(r(theta)) ///
        " (95% CI " %6.3f exp(r(ci_lb)) " to " %6.3f exp(r(ci_ub)) ")"
}

display as result "POOL2_WITHOUT_BRANAS"
meta summarize if pool == 2 & study != "Brañas 2017", random(dlaird) eform
display as result "Pool 2 excluding Branas (DL): k=" r(N) ", OR=" %6.3f exp(r(theta)) ///
    " (95% CI " %6.3f exp(r(ci_lb)) " to " %6.3f exp(r(ci_ub)) "), I2=" %6.2f r(I2) "%"

display as result "Completed all analyses and exported five figures."
log close frailty_meta
