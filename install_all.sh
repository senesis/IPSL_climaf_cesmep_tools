#!/bin/bash

# Installing a CliMAF version, a C-ESM-EP version and a conda
# environment for running CliMAF and C-ESM-EP, by accessing their
# repository and conda-forge. This includes some automated testing,
# and the creation of auxilliary files : a module file, a notebook
# launcher, and a version of setenv_C-ESM-EP.sh
# There is a toggle for de-activating each of the three major steps.

# S.Sénési 07/2022

# THE LIST OF CONDA PACKAGES TO INSTALL IS PROVIDED USING ENVIRONMENT
# VARIABLE 'modules' OR (IF IT IS NOT SET) BY SOURCING COLOCATED
# SCRIPT liste_modules.sh. For reference, this list is copied in the
# conda environment root directory, in file 'packages_list'

# install locations use parameters defined below. If test_install_dir is not set, they are :
# -------------------------------------------------------------------------------------------
#  - for climaf_notebook script: $bin_dir/notebook_env${env_label}_climaf${climaf_label}
#  - for environment module    : $module_dir/env${env_label}_climaf${climaf_label}
#  - for C-ESM-EP              : $cesmep_dir
#  - for a setenv_C-ESM-EP.sh  : $cesmep_dir/setenv_C-ESM-EP.sh
#  - for climaf                : $climaf_dir/${climaf_label}
#  - for conda environment     : $env_dir/env${env_label} 
#  - list of conda packages    : $env_dir/env${env_label}/packages_list

# If test_install_dir is set, then bin_dir, module_dir, climaf_dir and env_dir are set
# as sub-directores of test_install_dir

# env_label, if not exported, is set as the current date

# climaf_label, if not exported, is set as $climaf_branch
# (the label of the branch/tag to install)

# Any of the three steps (CliMAF install, C-ESM-EP install, conda
# environment creation) can be skipped using env variables
# climaf_install, cesmep_install and env_install (values
# can be 'yes'(default) or anything else (meaning 'no'))

# Env variable 'env_create' can be 'no', 'yes', or 'add'. 'add' is used
# for complementing an existing environment (e.g. by providing a value
# in env variable 'modules'); in that case, 'env_install' shoud be 'yes'

# Setting environment variablle 'do_env_test' to anything but 'yes' will
# shortcut the tests done when building the conda environment, and hence
# will must shorten that phase

# Created files and dirs are made writeable by the group, except if
# $writeable is set to no
writeable=${writeable:-yes}

setx=${setx:-no}
[ $setx = yes ] && set -x

if [[ $(uname -n) != spirit* ]] ; then 
    echo "This script is yet validated only on Spirit; carrying on at your own risks"
fi

if [ ! -z $test_install_dir ] ; then
    mkdir -p $test_install_dir
    test_install_dir=$(cd $test_install_dir; pwd)
fi

#####################################
# 1- About CliMAF
#####################################
# Where to get CliMAF from
climaf_repository=${climaf_repository:-https://github.com/rigoudyg/climaf}

# The name of the CliMAF branch we will use, or the name of a tag
#climaf_branch=${climaf_branch:-run_cesmep_on_spirit_and_at_TGCC}
climaf_branch=${climaf_branch:-master}

# climaf_label can be chosen freely; defaults to climaf branch name
climaf_label=${climaf_label:-${climaf_branch}}

# Where to install CliMAF directory
if [ -z $test_install_dir ] || [ $climaf_dir ] ; then 
    climaf_dir=${climaf_dir:-/net/nfs/tools/Users/SU/jservon/climaf_installs}
else
    climaf_dir=$test_install_dir/climaf_installs
fi
    
# Where should we put the module activating this CliMAF environment
module_ref_dir=/net/nfs/tools/Users/SU/modulefiles/jservon/climaf/
if [ -z $test_install_dir ] || [ $module_dir ]; then 
    module_dir=${module_dir:-$module_ref_dir}
else
    module_dir=$test_install_dir/modules
fi

# Where should we put command 'climaf_notebook'
if [ -z $test_install_dir ] || [ $install_dir ]; then 
    bin_dir=${bin_dir:-/net/nfs/tools/Users/SU/jservon/bin}
else
    bin_dir=$test_install_dir/bin
fi

# File associating an IP port to each registered user
# (used in notebook scripts)
user_ports=/net/nfs/tools/Users/SU/jservon/notebook_user_port.txt

# Should we actually install (and possibly test) CliMAF
climaf_install=${climaf_install:-yes}

# Should we test CliMAF. By default, yes iff we install CliMAF
climaf_test=${climaf_test:-$climaf_install}

#####################################
# 2- About the conda environment
########################################
# Which conda is used (through a module) and where is its base environment
conda_module=${conda_module:-anaconda3-py/2021.11}
conda_dir=${conda_dir:-/net/nfs/tools/python-anaconda/Anaconda3-2021.11/}
# We need a mamba
export mamba_dir=${mamba_dir:-/net/nfs/tools/Users/SU/jservon/mambaforge}

# The label for the created conda_environment
env_label=${env_label:-$(date +%Y%m%d)}

if [ -z $test_install_dir ] || [ $env_dir ]; then 
    env_dir=${env_dir:-/net/nfs/tools/Users/SU/jservon/spirit-2021.11_envs}
else
    env_dir=$test_install_dir/envs
fi

# Should we actually create or update this environment
env_install=${env_install:-yes}

#####################################
# 3- About C-ESM-EP
###########################################
# Where to get C-ESM-EP from
cesmep_repository=${cesmep_repository:-https://github.com/jservonnat/C-ESM-EP}

# Which branch (or tag) of C-ESM-EP repository should be used for test
cesmep_branch=${cesmep_branch:-spirit}

# Should we actually install CESMEP. If yes provide a
# directory for installing C-ESM-EP. It will hold a useful
# setenv_C-ESM-EP.sh, that invokes the relevant module
cesmep_install=${cesmep_install:-yes}
# Where to install C-ESM-EP directory
if [ -z $test_install_dir ] || [ $cesmep_dir ] ; then 
    cesmep_dir=${cesmep_dir:-/net/nfs/tools/Users/SU/jservon/cesmep_installs}
else
    cesmep_dir=$test_install_dir/cesmep_installs
fi
cesmep_dir=$cesmep_dir/$cesmep_branch

# Should we actually test CESMEP. If yes provide details
cesmep_test=${cesmep_test:-no}
reference_comparison=ref_comparison
reference_results=TBD
email=${email:-jerome.servonnat@lsce.ipsl.fr}
# You may control which CliMAF cache will be used for CESMEP tests, by
# setting 'cesmep_test_climaf_cache' but rather let a default
# dedicated one be used. It is up to you to clean it before tests
CESMEP_CLIMAF_CACHE=${cesmep_test_climaf_cache:-/scratchu/$USER/cesmep_test_cache}

#---------------------------------------------------------------------------------------------
# END of script parameters
#---------------------------------------------------------------------------------------------

[ $setx = yes ] && set +x
module -s purge
[ $setx = yes ] && set -x

cwd=$(pwd)
dir=$(cd $(dirname $0); pwd); export dir
env_dir=$(mkdir -p $env_dir ; cd $env_dir; pwd)
cesmep_dir=$(mkdir -p $cesmep_dir ; cd $cesmep_dir; pwd)
climaf_dir=$(mkdir -p $climaf_dir ; cd $climaf_dir; pwd)
module_dir=$(mkdir -p $module_dir ; cd $module_dir; pwd)
bin_dir=$(mkdir -p $bin_dir ; cd $bin_dir; pwd)

env_path=$env_dir/$env_label
module_path=$module_dir/env${env_label}_climaf${climaf_label}
module_ref_path=$module_ref_dir/env${env_label}_climaf${climaf_label}
nb_path=$bin_dir/notebook_env${env_label}_climaf${climaf_label}

export create=${env_create:-$env_install}

if [ $env_install = yes ] ; then 
    echo -e "\tCreating or complementing conda environment $env_label - this may take quite a while"
    #echo "----------------------------------------------------------------------------------------"
    log=env_install.log
    
    # Init variables for swiss_knife.sh
    export ANA=$conda_module  where=$env_dir python="python=3.10" channels="-c conda-forge -c r"
    export env=$env_label install=yes 

    # Source list of packages/modules if not set through an env. variable
    [ -z "$modules" ] && . $dir/liste_modules.sh
    export do_test=$do_env_test
    # Use bash -i so that 'conda activate' works
    bash -i $dir/swiss_knife.sh "$modules" > $log 2>&1

    [ $? -ne 0 ] && echo "Issue when creating the conda environment - see $log" && exit 1
    
    # Copy packages list in the environment root dir
    if [ $create = yes ] ; then 
	echo "modules=\"$modules\"" > $env_path/packages_list
    else
	echo "modules=\"$modules\"" >> $env_path/packages_list
    fi
    echo -e "\tOK ! \n\tPackages list is available at $env_path/packages_list"
    [ $writeable = yes ] && chmod -R g+w $env_path 2>/dev/null
    chmod -f g+w $env_dir $log
fi    


if [ $climaf_install = yes ] ; then 
    echo -e "\tInstalling Climaf branch or tag $climaf_branch at: "
    echo -e "\t\t$climaf_dir/$climaf_label"
    #echo "------------------------------------------------------------------------------------------"
    log=$(pwd)/climaf_install.log
    cd $climaf_dir
    rm -fR $climaf_label
    git clone -b $climaf_branch $climaf_repository ${climaf_label} > $log 2>&1
    [ $? -ne 0 ] && echo "Issue cloning CliMAF - See $log" && exit 1
    [ $writeable = yes ] && chmod -f -R g+w $climaf_label 2>/dev/null
    
    if [ $climaf_test = yes ] ; then 
	echo -e -n "\t\tInstall done, beginning test; in case of failure, look at ~/tmp/tests ..."
	test_modules="netcdfbasics period cache classes functions operators standard_operators "
	test_modules="$test_modules operators_derive operators_scripts cmacro driver dataloc "
	test_modules="$test_modules find_files html example_data_retrieval mcdo"
	graphic_modules="example_data_plot example_index_html" 
	[ $setx = yes ] && set +x
	module load $conda_module 
	conda deactivate 
	conda activate $env_path || (echo "Issue activating $env_path" ; exit 1)
	[ $setx = yes ] && set -x
	cd $climaf_label/tests
	./launch_tests_with_coverage.sh 1 3 "$test_modules" > $log 2>&1
	[ $? -ne 0 ] && echo "General CliMAF tests did not succeed - see $log" && exit 1
	./launch_tests_with_coverage.sh 1 3 "$graphic_modules" 0 spirit_IMv7 >> $log 2>&1
	[ $? -ne 0 ] && echo "CliMAF tests for graphics did not succeed - see $log" && exit 1
	echo -e "\t OK"
	[ $setx = yes ] && set +x
	conda deactivate
	[ $setx = yes ] && set -x
    fi
    chmod -f g+w $climaf_dir $log
    #
fi

if [ $climaf_install = yes ] || [ $env_install = yes -a ${env_create:-no} != add ] ; then 
    echo -e "\tCreating the module file for the new CliMAF environment, at \n\t\t$module_path "
    sed -e "s^CLIMAF_DIR^${climaf_dir}/${climaf_label}^g" -e "s^CONDA_ENV^${env_path}^g" \
	-e "s^CONDA_DIR^$conda_dir^g" -e "s^BIN_DIR^$bin_dir^g" -e "s^CLIMAF_LABEL^$climaf_label^g" \
	-e "s^NB_SCRIPT^$nb_path^g" $dir/climaf_module_template > $module_path
    [ $writeable = yes ] && chmod -f g+w $module_path 2>/dev/null
    #
    echo -e "\tCreating the script for launching notebooks at \n\t\t$nb_path "
    sed -e "s^MODULE_PATH^$module_path^g" -e "s^USER_PORTS^$user_ports^g" \
	$dir/climaf_notebook_template > $nb_path
    chmod +x $nb_path
    [ $writeable = yes ] && chmod -f g+w $nb_path 2>/dev/null
elif [ $env_install = yes ]; then
    if [ $module_ref_path != $module_path ] ; then 
	echo -e "\tCopying existing CliMAF Module at $module_path"
	cp $module_ref_path $module_path
    fi
fi

cd $cwd

if [ $cesmep_install = yes ] ; then
    cesmep_test_dir=$(pwd)/C-ESM-EP_test_dir
    rm -fR $cesmep_test_dir
    #
    echo -e "\tCloning C-ESM-EP code in $cesmep_test_dir"
    log=$(pwd)/cesmep_install.log
    git clone -c advice.detachedHead=false -b $cesmep_branch \
	$cesmep_repository $cesmep_test_dir >$log 2>&1
    [ $? -ne 0 ] && echo "\t\tIssue cloning C-ESM-EP - see $log" && exit 1
    rm $log
    [ $writeable = yes ] && chmod -f -R g+w $cesmep_test_dir 2>/dev/null
    #
    cd $cesmep_test_dir
    sed -i -e "s^emodule=.*^emodule=$module_path^g"  setenv_C-ESM-EP.sh
    export CESMEP_CLIMAF_CACHE
    #
    # Want to make sure that created module alone is enough for a successful run
    [ $setx = yes ] && set +x    
    module -s purge 
    PYTHONPATH="" 
    module -s load $module_path
    [ $setx = yes ] && set -x
    #
    echo -e -n "\tLaunching run_C-ESM-EP.py with arg 'url'..."
    python run_C-ESM-EP.py standard_comparison url > $log
    [ $? -ne 0 ] && echo -e "\n\t\tIssue - see $log" && exit 1
    echo -e "OK"
    #
    # cesmep_test = yes IS NOT YET VALIDATED ! An agreement on ref comparison is missing
    if [ $cesmep_test = yes ] ; then
	if [ -f tests/check_ref_comparison.sh ] ; then 
	    echo -e "\t\tChecking results for reference_comparison \n"
	    tests/check_ref_comparison.sh $reference_comparison $reference_results $email
	fi
    
	./launch_test_comparison.sh test_comparison reference_comparison
	[ $? -ne 0 ] && echo "Issue running test comparison- see above" && exit 1
    
	echo
	echo "---------------------------------------------------------------------------------"
	echo -e "\tPlease check completion of the jobs listed above, and have a look at the results"
	echo -e "\tAfter job completion, you may also launch this command :"
	echo -e "\t\t$(pwd)/compare_results.sh"
	echo
    fi
    echo -e "\tDon't forget to manage (erase) temporary directories : "
    echo -e "\t\t- $(pwd) "
    echo -e "\t\t- $CESMEP_CLIMAF_CACHE"
    chmod -f g+w $log $cesmep_test_dir
    #
    # Finishing install. Use again git clone for getting a clean source tree
    #
    cd ..
    echo -e "\tInstalling C-ESM-EP code at $cesmep_dir"
    #rm -fR $cesmep_dir
    log=$(pwd)/cesmep_install.log
    git clone -c advice.detachedHead=false -b $cesmep_branch \
	$cesmep_repository $cesmep_dir #> $log 2>&1
    [ $? -ne 0 ]  && echo "Issue cloning C-ESM-EP " && exit 1
    #rm $log
    echo -e "\tCreating the setenv file you should use, at: "
    echo -e "\t\t$(pwd)/setenv_C-ESM-EP.sh "
    cp $cesmep_test_dir/setenv_C-ESM-EP.sh  . 
    [ $writeable = yes ] && chmod -f -R g+w $cesmep_dir 2>/dev/null
fi


