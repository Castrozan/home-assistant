import ipaddress

import home_assistant_air_conditioner_recover_ip as recover_ip_module
import midea_device_discovery

HOME_ASSISTANT_COMMAND_MODULE = recover_ip_module


class TestParseLocalIpv4Networks:
    def test_skips_docker_and_tailscale_and_oversized_networks(self):
        sample_output = (
            "3: wlan0    inet 198.18.4.170/21 brd 198.18.7.255 scope global "
            "wlan0\n"
            "5: docker0    inet 198.19.0.1/16 brd 198.19.255.255 scope global "
            "docker0\n"
            "7: tailscale0    inet 203.0.113.100/32 scope global tailscale0\n"
            "9: bigif    inet 198.51.100.5/8 scope global bigif\n"
        )
        result = midea_device_discovery.parse_local_ipv4_networks_from_ip_address_command_output(
            sample_output
        )
        assert result == [ipaddress.ip_network("198.18.0.0/21")]

    def test_skips_single_host_networks(self):
        sample_output = "11: somevpn    inet 203.0.113.40/32 scope global somevpn\n"
        result = midea_device_discovery.parse_local_ipv4_networks_from_ip_address_command_output(
            sample_output
        )
        assert result == []


class TestEnumerateUniqueHostAddresses:
    def test_deduplicates_overlapping_networks(self):
        networks = [
            ipaddress.ip_network("192.0.2.0/30"),
            ipaddress.ip_network("192.0.2.0/30"),
        ]
        result = midea_device_discovery.enumerate_unique_host_addresses_across_networks(
            networks
        )
        assert result == ["192.0.2.1", "192.0.2.2"]

    def test_respects_maximum_host_addresses(self):
        networks = [ipaddress.ip_network("198.51.100.0/24")]
        result = midea_device_discovery.enumerate_unique_host_addresses_across_networks(
            networks, maximum_host_addresses=5
        )
        assert len(result) == 5


class TestScanAddressesForOpenMideaPort:
    def test_returns_only_addresses_with_open_port(self, monkeypatch):
        open_set = {"198.51.100.5", "198.51.100.99"}
        monkeypatch.setattr(
            midea_device_discovery,
            "check_midea_port_open",
            lambda ip: ip in open_set,
        )
        result = midea_device_discovery.scan_addresses_for_open_midea_port(
            ["198.51.100.1", "198.51.100.5", "198.51.100.42", "198.51.100.99"]
        )
        assert result == ["198.51.100.5", "198.51.100.99"]

    def test_empty_input_returns_empty(self):
        result = midea_device_discovery.scan_addresses_for_open_midea_port([])
        assert result == []


class TestFilterAddressesConfirmedAsMideaDevices:
    def test_keeps_only_addresses_with_midea_udp_response(self, monkeypatch):
        midea_set = {"198.51.100.5"}
        monkeypatch.setattr(
            midea_device_discovery,
            "probe_address_appears_to_be_midea_device",
            lambda ip: ip in midea_set,
        )
        result = midea_device_discovery.filter_addresses_confirmed_as_midea_devices(
            ["198.51.100.5", "198.51.100.42"]
        )
        assert result == ["198.51.100.5"]


class TestPickBestMideaCandidateAddress:
    def test_prefers_confirmed_over_unconfirmed(self, capsys):
        result = midea_device_discovery.pick_best_midea_candidate_address(
            confirmed_midea_addresses=["198.51.100.5"],
            all_port_open_addresses=["198.51.100.5", "198.51.100.42"],
        )
        assert result == "198.51.100.5"
        stderr_output = capsys.readouterr().err
        assert "198.51.100.42" in stderr_output

    def test_falls_back_to_tcp_only_when_no_udp_confirmation(self, capsys):
        result = midea_device_discovery.pick_best_midea_candidate_address(
            confirmed_midea_addresses=[],
            all_port_open_addresses=["198.51.100.42"],
        )
        assert result == "198.51.100.42"
        assert "TCP-only" in capsys.readouterr().err

    def test_warns_and_picks_first_when_multiple_confirmed(self, capsys):
        result = midea_device_discovery.pick_best_midea_candidate_address(
            confirmed_midea_addresses=["198.51.100.5", "198.51.100.7"],
            all_port_open_addresses=["198.51.100.5", "198.51.100.7"],
        )
        assert result == "198.51.100.5"
        stderr_output = capsys.readouterr().err
        assert "multiple midea candidates" in stderr_output
