##########################################
# Install the cluster
##########################################
function nodes_install_cluster() {
    local specific_node_names="$1"
    local specific_node_names_list="$(echo "${specific_node_names}" | tr ',' ' ')"

    local control_plane_nodes=""
    local worker_nodes=""

    local main_hostname=$(manifest_read_yaml "[.nodes[] | select(.control_plane == true)] | .[0].hostname")
    if [[ -z "${main_hostname}" || "${main_hostname}" == "null" ]]; then
        print_status "error" "No control plane nodes are defined in the manifest"
        exit 1
    fi

    # Every control plane node is a haproxy backend and a kubeadm join target, so each one needs an address
    local control_planes_without_address=$(manifest_read_yaml ".nodes[] | select(.control_plane == true) | select(.kubernetes.apiserver_advertise_address == null or .kubernetes.apiserver_advertise_address == \"\") | .hostname")
    if [[ -n "${control_planes_without_address}" ]]; then
        print_status "error" "kubernetes.apiserver_advertise_address is not set for control plane node(s): $(echo ${control_planes_without_address})"
        exit 1
    fi

    if [[ -n "${specific_node_names}" ]]; then
        print_status "info" "Working with nodes: ${specific_node_names_list}"

        # Every requested name must exactly match a hostname from the manifest
        local manifest_hostnames=$(manifest_read_yaml ".nodes[].hostname")
        local node_name
        local main_is_selected="no"
        for node_name in ${specific_node_names_list}; do
            if ! grep -qxF -- "${node_name}" <<< "${manifest_hostnames}"; then
                print_status "error" "Node '${node_name}' is not found in the manifest. Available nodes: $(echo ${manifest_hostnames})"
                exit 1
            fi
            if [[ "${node_name}" == "${main_hostname}" ]]; then
                main_is_selected="yes"
            fi
        done

        # The main control plane node is not being applied, so it must already be running
        if [[ "${main_is_selected}" == "no" ]]; then
            local first_selected_node=$(manifest_read_yaml ".nodes[] | select(.hostname == \"${specific_node_names_list%% *}\")")
            kubernetes_ensure_main_node_initialised "${first_selected_node}"
        fi

        local nodes_select_string=""
        for node_name in ${specific_node_names_list}; do
            nodes_select_string+=".hostname == \"${node_name}\" or "
        done
        nodes_select_string="${nodes_select_string% or }"

        local nodes=$(manifest_read_yaml "[.nodes[] | select(${nodes_select_string})]")

        if [[ -n "${nodes}" ]]; then
            control_plane_nodes="$(yq "[.[] | select(.control_plane == true)]" <<< "${nodes}")"
            worker_nodes="$(yq "[.[] | select(.control_plane == false)]" <<< "${nodes}")"
        fi
    else
        local control_plane_nodes=$(manifest_read_yaml "[.nodes[] | select(.control_plane == true)]")
        local worker_nodes=$(manifest_read_yaml "[.nodes[] | select(.control_plane == false)]")
    fi

    nodes_install_control_plane "$control_plane_nodes"
    nodes_install_worker "$worker_nodes"
}


##########################################
# Install the control plane nodes
##########################################
function nodes_install_control_plane() {
    local nodes="$1"
    local nodes_count=$(echo "${nodes}" | yq length)
    local main_hostname=$(manifest_read_yaml "[.nodes[] | select(.control_plane == true)] | .[0].hostname")
    local i

    for ((i=0; i<nodes_count; i++)); do
        local node=$(yq ".[$i]" <<< "${nodes}")
        local hostname=$(yq ".hostname" <<< "${node}")

        print_status "info" "---------- Working with control plane node ${hostname} ----------"
        os_kubeapiserver_interface "${node}"
        os_sysctl "${node}"
        os_kernel_modules "${node}"
        packages_apt_install "${node}"
        packages_runtime_install "${node}"
        packages_haproxy_install "${node}"

        kubernetes_install_binaries "${node}"
        kubernetes_kubeadm_upgrade "${node}"

        # Only the main control plane node from the manifest initialises the cluster
        if [[ "${hostname}" == "${main_hostname}" ]]; then
            kubernetes_kubeadm_control_plane_init "${node}"
            kubernetes_kubeadm_certs_renew "${node}"
        else
            kubernetes_kubeadm_control_plane_join "${node}"
        fi

        kubernetes_kubelet_patch_config "${node}"
        kubernetes_kubectl_label_node "${node}"
    done
}


##########################################
# Install the worker nodes
##########################################
function nodes_install_worker() {
    local nodes="$1"

    local nodes_count=$(echo "${nodes}" | yq length)
    local i
    for ((i=0; i<nodes_count; i++)); do
        local node=$(yq ".[$i]" <<< "${nodes}")
        local hostname=$(yq ".hostname" <<< "${node}")

        print_status "info" "---------- Working with worker node ${hostname} ----------"
        os_kubeapiserver_interface "${node}"
        os_sysctl "${node}"
        os_kernel_modules "${node}"
        packages_apt_install "${node}"
        packages_runtime_install "${node}"
        packages_haproxy_install "${node}"

        kubernetes_install_binaries "${node}"
        kubernetes_kubeadm_upgrade "${node}"
        kubernetes_kubeadm_worker_join "${node}"
        kubernetes_kubelet_patch_config "${node}"
        kubernetes_kubectl_label_node "${node}"
    done
}
