#!/usr/bin/env bats

if [ "${PATH#*/usr/local/khcontrolpanel/bin*}" = "$PATH" ]; then
    . /etc/profile.d/khcontrolpanel.sh
fi

load 'test_helper/bats-support/load'
load 'test_helper/bats-assert/load'
load 'test_helper/bats-file/load'


function random() {
    head /dev/urandom | tr -dc 0-9 | head -c$1
}

function setup() {
    source /tmp/khcontrolpanel-api-env.sh
    source $KHCP/func/main.sh
    source $KHCP/conf/khcontrolpanel.conf
    source $KHCP/func/ip.sh
}

@test "[Fail][ Admin/password ] Legacy authentication is removed" {
    run curl -k -s -X POST -H "Content-Type: application/x-www-form-urlencoded" -d "user=admin&password=$password&returncode=no&cmd=v-list-users&arg1=plain" "https://$server:$port/api/index.php"
    assert_success
    assert_output --partial "data received is null or invalid"
}

@test "[Fail][ Hash ] Legacy API key is removed" {
    run curl -k -s -X POST -H "Content-Type: application/x-www-form-urlencoded" -d "hash=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa&returncode=no&cmd=v-list-users&arg1=plain" "https://$server:$port/api/index.php"
    assert_success
    assert_output --partial "data received is null or invalid"
}

@test "[Fail][ Hash ] Array hash" {
    run curl -k -s -X POST -H "Content-Type: application/x-www-form-urlencoded" -d "hash[]=aaaaaaaaaaaaaaaa&returncode=no&cmd=v-list-users&arg1=plain" "https://$server:$port/api/index.php"
    assert_success
    assert_output --partial "hash must be a string"
}

@test "[Fail][ APIV2 ] Create new user" {
    run curl -k -s -X POST -H "Content-Type: application/x-www-form-urlencoded" -d "hash=$accesskey&returncode=yes&cmd=v-add-user&arg1=khcontrolpaneltest&arg2=strongpassword&arg3=info@khcontrolpanel.com" "https://$server:$port/api/index.php"
    assert_success
    assert_output --partial "don't have permission to run the command v-add-user"
}

@test "[Success][ Local ] Add user" {
    run v-add-user khcontrolpaneltest 1234BCD info@khcontrolpanel.com
    assert_success
}

@test "[Success][ Local ] Add DNS domain" {
    run v-add-dns-domain khcontrolpaneltest ilovekhcontrolpanel.com 127.0.0.1
    assert_success
}

@test "[Success][ APIV2 ] Add remote DNS host" {
    run v-add-remote-dns-host $server $port "$accesskey" '' api 'khcontrolpaneltest'
    assert_success
}

@test "[Success][ APIV2 ] Sync DNS cluster 1" {
    run v-sync-dns-cluster
    assert_success
}

@test "[Success][ Local ] nslookup ilovekhcontrolpanel.com" {
    run nslookup ilovekhcontrolpanel.com $server
    assert_success
    assert_output --partial "127.0.0.1"
}

@test "[Success][ Local ] Add DNS domain 2" {
    run v-add-dns-domain khcontrolpaneltest ilovekhcontrolpanel.org 127.0.0.1
    assert_success
}

@test "[Success][ Local ] Add DNS record" {
    run v-add-dns-record khcontrolpaneltest ilovekhcontrolpanel.org test A 127.0.0.1 yes 20
    assert_success
}

@test "[Success][ Local ] nslookup test.ilovekhcontrolpanel.org" {
    run nslookup test.ilovekhcontrolpanel.org $server
    assert_failure 1
    assert_output --partial "REFUSED"

    run nslookup test.ilovekhcontrolpanel.org localhost
    assert_success
    assert_output --partial "127.0.0.1"
}

@test "[Success][ APIV2 ] Sync DNS cluster 2" {
    run v-sync-dns-cluster
    assert_success

    run nslookup test.ilovekhcontrolpanel.org $server
    assert_success
    assert_output --partial "127.0.0.1"
}

@test "[Success][ Local ] Delete DNS record" {
    run v-delete-dns-record khcontrolpaneltest ilovekhcontrolpanel.org 20
    assert_success
}

@test "[Success][ Local ] nslookup test.ilovekhcontrolpanel.org 2" {
    run nslookup test.ilovekhcontrolpanel.org $server
    assert_success
    assert_output --partial "127.0.0.1"

    run nslookup test.ilovekhcontrolpanel.org localhost
    assert_failure
}

@test "[Success][ APIV2 ] Sync DNS cluster 3" {
    run v-sync-dns-cluster
    assert_success

    run nslookup test.ilovekhcontrolpanel.org $server
    assert_failure
}


@test "[Success][ APIV2 ] Delete remote DNS host" {
    run v-delete-remote-dns-host $server
    assert_success
}


@test "[Success][ Local ] Delete user" {
    run v-delete-user khcontrolpaneltest
    assert_success
}
