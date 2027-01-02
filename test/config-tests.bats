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
    # echo "# Setup_file" > &3
    if [ $BATS_TEST_NUMBER = 1 ]; then
        echo 'user=test-5285' > /tmp/khcontrolpanel-test-env.sh
        echo 'user2=test-5286' >> /tmp/khcontrolpanel-test-env.sh
        echo 'userbk=testbk-5285' >> /tmp/khcontrolpanel-test-env.sh
        echo 'userpass1=test-5285' >> /tmp/khcontrolpanel-test-env.sh
        echo 'userpass2=t3st-p4ssw0rd' >> /tmp/khcontrolpanel-test-env.sh
        echo 'KHCP=/usr/local/khcontrolpanel' >> /tmp/khcontrolpanel-test-env.sh
        echo 'domain=test-5285.khcontrolpanel.com' >> /tmp/khcontrolpanel-test-env.sh
        echo 'domainuk=test-5285.khcontrolpanel.com.uk' >> /tmp/khcontrolpanel-test-env.sh
        echo 'rootdomain=testkhcontrolpanel.com' >> /tmp/khcontrolpanel-test-env.sh
        echo 'subdomain=cdn.testkhcontrolpanel.com' >> /tmp/khcontrolpanel-test-env.sh
        echo 'database=test-5285_database' >> /tmp/khcontrolpanel-test-env.sh
        echo 'dbuser=test-5285_dbuser' >> /tmp/khcontrolpanel-test-env.sh
    fi

    source /tmp/khcontrolpanel-test-env.sh
    source $KHCP/func/main.sh
    source $KHCP/conf/khcontrolpanel.conf
    source $KHCP/func/ip.sh
}

@test "Setup Test domain" {
    run v-add-user $user $user $user@khcontrolpanel.com default "Super Test"
    assert_success
    refute_output

    run v-add-web-domain $user 'testkhcontrolpanel.com'
    assert_success
    refute_output

    ssl=$(v-generate-ssl-cert "testkhcontrolpanel.com" "info@testkhcontrolpanel.com" US CA "Orange County" KhControlPanel IT "mail.$domain" | tail -n1 | awk '{print $2}')
    mv $ssl/testkhcontrolpanel.com.crt /tmp/testkhcontrolpanel.com.crt
    mv $ssl/testkhcontrolpanel.com.key /tmp/testkhcontrolpanel.com.key

    # Use self signed certificates during last test
    run v-add-web-domain-ssl $user testkhcontrolpanel.com /tmp
    assert_success
    refute_output
}

@test "Web Config test" {
    for template in $(v-list-web-templates plain); do
        [ "$template" = app ] && continue # managed by v-add-web-domain-app
        run v-change-web-domain-tpl $user testkhcontrolpanel.com $template
        assert_success
        refute_output
    done
}

@test "Proxy Config test" {
    if [ "$PROXY_SYSTEM" = "nginx" ]; then
        for template in $(v-list-proxy-templates plain); do
            [ "$template" = app ] && continue # managed by v-add-web-domain-app
            run v-change-web-domain-proxy-tpl $user testkhcontrolpanel.com $template
            assert_success
            refute_output
        done
    else
        skip "Proxy not installed"
    fi
}

@test "Clean up" {
    run v-delete-user $user
    assert_success
    refute_output
}
