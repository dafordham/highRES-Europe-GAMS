* Climate-Robust Pathways: fix the fleet, for a dispatch (fix_fleet)
* or floor it, for an expansion (fleet_floor). highres.gms includes this
* file when one of the two is set.

* fix_fleet and fleet_floor read the same .dd (written by caps2dd.py).
* existing capacity is fixed either way. new capacity is fixed for a dispatch
* (fix_fleet), and only constrained from below for an expansion (fleet_floor), so it can only grow.
*
* VRE is fixed per grid cell, never per zone: fixing both over-determines the
* model, fixing only the zone lets the optimiser move VRE around, which is
* investing, not dispatching. 

$ifThen.bothfleet NOT "%fix_fleet%" == ""
$if NOT "%fleet_floor%" == "" $abort fix_fleet and fleet_floor are mutually exclusive: one pins capacity for a dispatch, the other constrains it from below for an expansion
$endIf.bothfleet

* caps2dd.py writes every parameter below into the .dd, even the empty
* ones. So if a name here and in the .dd don't match, GAMS stops at compile
* time (error 141) instead of fixing that capacity to zero.
* The .dd loads at compile time and the zeroing runs later, at execution, so it would wipe the fleet.

parameters
par_fix_new_pcap_z(z,g)            fixed new non-VRE capacity by zone
par_fix_exist_pcap_z(z,g)          fixed existing non-VRE capacity by zone
par_fix_new_vre_pcap_r(z,vre,r)    fixed new VRE capacity by grid cell
par_fix_exist_vre_pcap_r(z,vre,r)  fixed existing VRE capacity by grid cell
$IF "%storage%" == ON par_fix_new_store_pcap_z(z,s)
$IF "%storage%" == ON par_fix_exist_store_pcap_z(z,s)
$IF "%storage%" == ON par_fix_new_store_ecap_z(z,s)
$IF "%storage%" == ON par_fix_exist_store_ecap_z(z,s)
$IF "%hydrores%" == ON par_fix_new_hydro_ecap_z(z,hydro_res)
$IF "%hydrores%" == ON par_fix_exist_hydro_ecap_z(z,hydro_res)
par_fix_new_trans_pcap(z,z_alias,trans)
par_fix_exist_trans_pcap(z,z_alias,trans)
;

$INCLUDE %datafolderpath%/%fleet_dd%.dd
;

* Zonal VRE is left free, VRE is fixed per grid cell below.
* vre_lim is (vre,z,r) but the variables are (z,vre,r), so it goes in a
* dollar condition, not the index.

var_exist_pcap_z.LO(z,vre) = 0.;
var_exist_pcap_z.UP(z,vre) = inf;
var_new_pcap_z.LO(z,vre)   = 0.;
var_new_pcap_z.UP(z,vre)   = inf;

* Existing capacity is fixed in both modes. Transmission overrides
* trans_inv on purpose, the lines are part of the fleet. EV storage isn't
* treated separately, fine with EV off, check before turning it on.

var_exist_pcap_z.FX(z,g)$(not vre(g)) = par_fix_exist_pcap_z(z,g);
var_exist_vre_pcap_r.FX(z,vre,r)$(vre_lim(vre,z,r)) = par_fix_exist_vre_pcap_r(z,vre,r);
$IF "%storage%" == ON var_exist_store_pcap_z.FX(z,s) = par_fix_exist_store_pcap_z(z,s);
$IF "%storage%" == ON var_exist_store_ecap_z.FX(z,s) = par_fix_exist_store_ecap_z(z,s);
$IF "%hydrores%" == ON var_exist_hydro_ecap_z.FX(z,hydro_res) = par_fix_exist_hydro_ecap_z(z,hydro_res);
var_exist_trans_pcap.FX(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = par_fix_exist_trans_pcap(z,z_alias,trans);

$ifThen.mode "%fleet_floor%" == ""

* Dispatch: new capacity is fixed at what was built.

var_new_pcap_z.FX(z,g)$(not vre(g)) = par_fix_new_pcap_z(z,g);
var_new_vre_pcap_r.FX(z,vre,r)$(vre_lim(vre,z,r)) = par_fix_new_vre_pcap_r(z,vre,r);
$IF "%storage%" == ON var_new_store_pcap_z.FX(z,s) = par_fix_new_store_pcap_z(z,s);
$IF "%storage%" == ON var_new_store_ecap_z.FX(z,s) = par_fix_new_store_ecap_z(z,s);
$IF "%hydrores%" == ON var_new_hydro_ecap_z.FX(z,hydro_res) = par_fix_new_hydro_ecap_z(z,hydro_res);
var_new_trans_pcap.FX(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = par_fix_new_trans_pcap(z,z_alias,trans);

* A dispatch builds nothing, so the limits on how much can be built are
* lifted. The expansion can end a bit over a limit, within CPLEX's tolerance, and fixing that exactly made
* the dispatch infeasible.
* eq_area_max is left out too, in highres.gms.

var_tot_pcap_z.LO(z,g) = 0;
var_tot_pcap_z.UP(z,g) = inf;
$IF "%storage%" == ON var_tot_store_pcap_z.LO(z,s) = 0;
$IF "%storage%" == ON var_tot_store_pcap_z.UP(z,s) = inf;
$IF "%storage%" == ON var_tot_store_ecap_z.LO(z,s) = 0;
$IF "%storage%" == ON var_tot_store_ecap_z.UP(z,s) = inf;
$IF "%hydrores%" == ON var_tot_hydro_ecap_z.LO(z,hydro_res) = 0;
$IF "%hydrores%" == ON var_tot_hydro_ecap_z.UP(z,hydro_res) = inf;

$else.mode

* Expansion: new capacity can only grow from what was built.
* The floor sits a little under what the last expansion built, by
* floor_tol tolerance. CPLEX can leave a value slightly above its own upper bound, by
* up to eprhs, its feasibility tolerance. A floor at that value would sit above the upper bound, and GAMS refuses .LO > .UP, so here we keep floor_tol equal to eprhs.

scalar floor_tol   equal to CPLEX eprhs (default 1e-6) / 1e-6 /;

var_new_pcap_z.LO(z,g)$(not vre(g)) = max(0., par_fix_new_pcap_z(z,g) - floor_tol);
var_new_vre_pcap_r.LO(z,vre,r)$(vre_lim(vre,z,r)) = max(0., par_fix_new_vre_pcap_r(z,vre,r) - floor_tol);
$IF "%storage%" == ON var_new_store_pcap_z.LO(z,s) = max(0., par_fix_new_store_pcap_z(z,s) - floor_tol);
$IF "%storage%" == ON var_new_store_ecap_z.LO(z,s) = max(0., par_fix_new_store_ecap_z(z,s) - floor_tol);
$IF "%hydrores%" == ON var_new_hydro_ecap_z.LO(z,hydro_res) = max(0., par_fix_new_hydro_ecap_z(z,hydro_res) - floor_tol);
var_new_trans_pcap.LO(z,z_alias,trans)$(trans_links(z,z_alias,trans)) = max(0., par_fix_new_trans_pcap(z,z_alias,trans) - floor_tol);

$endIf.mode
