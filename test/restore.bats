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



function validate_web_domain() {
    local user=$1
    local domain=$2
    local webproof=$3
    local webpath=${4}
    local valwebpath=${5}

    refute [ -z "$user" ]
    refute [ -z "$domain" ]
    refute [ -z "$webproof" ]

    source $KHCP/func/ip.sh

    run v-list-web-domain $user $domain
    assert_success

    USER_DATA=$KHCP/data/users/$user
    local domain_ip=$(get_object_value 'web' 'DOMAIN' "$domain" '$IP')
    SSL=$(get_object_value 'web' 'DOMAIN' "$domain" '$SSL')
    domain_ip=$(get_real_ip "$domain_ip")

    if [ -z $valwebpath ]; then
        if [ ! -z $webpath ]; then
            domain_docroot=$(get_object_value 'web' 'DOMAIN' "$domain" '$CUSTOM_DOCROOT')
            if [ -n "$domain_docroot" ] && [ -d "$domain_docroot" ]; then
                assert_file_exist "${domain_docroot}/${webpath}"
            else
                assert_file_exist "${HOMEDIR}/${user}/web/${domain}/public_html/${webpath}"
            fi
        fi
    fi
    # Test HTTP
    # Pin port 443 too: when SSL_FORCE is on, --location follows the redirect to
    # https://, which would otherwise resolve through /etc/hosts
    run curl --location --silent --show-error --insecure --resolve "${domain}:80:${domain_ip}" --resolve "${domain}:443:${domain_ip}" "http://${domain}/${webpath}"
    assert_success
    assert_output --partial "$webproof"

    # Test HTTPS
    if [ "$SSL" = "yes" ]; then
        run v-list-web-domain-ssl $user $domain
        assert_success

        run curl --location --silent --show-error --insecure --resolve "${domain}:443:${domain_ip}" "https://${domain}/${webpath}"
        assert_success
        assert_output --partial "$webproof"
    fi
}

#----------------------------------------------------------#
#                     Backup / Restore                     #
#----------------------------------------------------------#

#Test backup
#  KhControlPanel v1.1.1 archive contains:
#    user: khcontrolpanel111
#    web:
#      - test.khcontrolpanel.com (+SSL self-signed)
#    dns:
#      - test.khcontrolpanel.com
#    mail:
#      - test.khcontrolpanel.com
#    mail acc:
#      - testaccount@test.khcontrolpanel.com
#    db:
#      - khcontrolpanel111_db
#    cron:
#      - 1: /bin/true
#  KhControlPanel 1.7.0 archive contains (As zstd format)
#    user: khcontrolpanel131
#    web:
#      - test.khcontrolpanel.com (+SSL self-signed)
#        FTP Account
#        Awstats enabled
#    dns:
#      - test.khcontrolpanel.com
#    mail:
#      - test.khcontrolpanel.com
#        Ratelimit: 10
#    mail acc:
#      - testaccount@test.khcontrolpanel.com
#           Alias: info@test.khcontrolpanel.com
#           Ratelimit: 20
#      - support@test.khcontrolpanel.com
#    db:
#      - khcontrolpanel170_db
#    cron:
#      - 1: /bin/true
#  Vesta 0.9.8-23 archive contains:
#    user: vesta09823
#    web:
#      - vesta09823.tld (+SSL self-signed)
#    dns:
#      - vesta09823.tld
#    mail:
#      - vesta09823.tld
#    mail acc:
#      - testaccount@vesta09823.tld
#    db:
#      - vesta09823_db
#    cron:
#      - 1: /bin/true
#

@test "Check if test.khcontrolpanel.com is present" {
	assert_file_contains /etc/hosts test.khcontrolpanel.com
}

# Testing KhControlPanel backups
@test "Restore[1]: KhControlPanel archive for a non-existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    mkdir -p /backup

    local archive_name="khcontrolpanel111.2020-03-26"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[1]: From KhControlPanel [WEB]" {
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk $domain 'Hello KhControlPanel'
}

@test "Restore[1]: From KhControlPanel [DNS]" {
    local domain="test.khcontrolpanel.com"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[1]: From KhControlPanel [MAIL]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[1]: From KhControlPanel [MAIL-Account]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
}

@test "Restore[1]: From KhControlPanel [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[1]: From KhControlPanel [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}

@test "Restore[1]: From KhControlPanel Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}


@test "Restore[2]: KhControlPanel archive over a existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    if [ ! -d "$HOMEDIR/$userbk" ]; then
        run v-add-user $userbk $userbk test@khcontrolpanel.com
        assert_success
    fi

    mkdir -p /backup

    local archive_name="khcontrolpanel111.2020-03-26"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[2]: From KhControlPanel [WEB]" {
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk "${domain}" 'Hello KhControlPanel'
}

@test "Restore[2]: From KhControlPanel [DNS]" {
    local domain="test.khcontrolpanel.com"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[2]: From KhControlPanel [MAIL]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[2]: From KhControlPanel [MAIL-Account]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
}

@test "Restore[2]: From KhControlPanel [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[2]: From KhControlPanel [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}

@test "Restore[2]: From KhControlPanel Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}

@test "Restore[3]: KhControlPanel (zstd) archive for a non-existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    mkdir -p /backup

    local archive_name="khcontrolpanel170.2022-08-23"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[3]: From KhControlPanel [WEB]" {
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk $domain 'Hello KhControlPanel'
}

@test "Restore[3]: From KhControlPanel [WEB] FTP" {
    local domain="test.khcontrolpanel.com"
    assert_file_contains /etc/passwd "$userbk_test"
    assert_file_contains /etc/passwd "/home/$userbk/web/$domain"
}

@test "Restore[3]: From KhControlPanel [WEB] Awstats" {
    local domain="test.khcontrolpanel.com"
    assert_file_exist /home/$userbk/conf/web/$domain/awstats.conf
}

@test "Restore[3]: From KhControlPanel [WEB] Custom rule" {
    # check if custom rule is still working
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk $domain 'khcontrolpanel-yes' '/khcontrolpanel/khcontrolpanel' 'no'
}


@test "Restore[3]: From KhControlPanel [DNS]" {
    local domain="test.khcontrolpanel.com"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[3]: From KhControlPanel [MAIL]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[3]: From KhControlPanel [MAIL-Account]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
    # Check if alias is created
    assert_file_contains /etc/exim4/domains/$domain/aliases "testaccount@$domain"
    # Check if expected rate limits are set
    assert_file_contains /etc/exim4/domains/$domain/limits "testaccount@$domain:20"
    assert_file_contains /etc/exim4/domains/$domain/limits "support@$domain:10"
}

@test "Restore[3]: From KhControlPanel [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[3]: From KhControlPanel [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}


@test "Restore[3]: From KhControlPanel Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}

@test "Restore[4]: KhControlPanel (zstd) archive for a existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    if [ ! -d "$HOMEDIR/$userbk" ]; then
        run v-add-user $userbk $userbk test@khcontrolpanel.com
        assert_success
    fi

    mkdir -p /backup

    local archive_name="khcontrolpanel170.2022-08-23"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[4]: From KhControlPanel [WEB]" {
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk $domain 'Hello KhControlPanel'
}

@test "Restore[4]: From KhControlPanel [WEB] FTP" {
    local domain="test.khcontrolpanel.com"
    assert_file_contains /etc/passwd "$userbk_test"
    assert_file_contains /etc/passwd "/home/$userbk/web/$domain"
}

@test "Restore[4]: From KhControlPanel [WEB] Awstats" {
    local domain="test.khcontrolpanel.com"
    assert_file_exist /home/$userbk/conf/web/$domain/awstats.conf
}

@test "Restore[4]: From KhControlPanel [WEB] Custom rule" {
    # check if custom rule is still working
    local domain="test.khcontrolpanel.com"
    validate_web_domain $userbk $domain 'khcontrolpanel-yes' '/khcontrolpanel/khcontrolpanel' 'no'
}


@test "Restore[4]: From KhControlPanel [DNS]" {
    local domain="test.khcontrolpanel.com"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[4]: From KhControlPanel [MAIL]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[4]: From KhControlPanel [MAIL-Account]" {
    local domain="test.khcontrolpanel.com"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
    # Check if alias is created
    assert_file_contains /etc/exim4/domains/$domain/aliases "testaccount@$domain"
    # Check if expected rate limits are set
    assert_file_contains /etc/exim4/domains/$domain/limits "testaccount@$domain:20"
    assert_file_contains /etc/exim4/domains/$domain/limits "support@$domain:10"
}

@test "Restore[4]: From KhControlPanel [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[4]: From KhControlPanel [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}

@test "Restore[4]: From KhControlPanel Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}


# Testing Vesta Backups
@test "Restore[1]: Vesta archive for a non-existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    mkdir -p /backup

    local archive_name="vesta09823.2018-10-18"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[1]: From Vesta [WEB]" {
    local domain="vesta09823.tld"
    validate_web_domain $userbk $domain 'Hello Vesta'
}

@test "Restore[1]: From Vesta [DNS]" {
    local domain="vesta09823.tld"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[1]: From Vesta [MAIL]" {
    local domain="vesta09823.tld"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[1]: From Vesta [MAIL-Account]" {
    local domain="vesta09823.tld"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
}

@test "Restore[1]: From Vesta [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[1]: From Vesta [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}

@test "Restore[1]: From Vesta Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}


@test "Restore[2]: Vesta archive over a existing user" {
    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    if [ ! -d "$HOMEDIR/$userbk" ]; then
        run v-add-user $userbk $userbk test@khcontrolpanel.com
        assert_success
    fi

    mkdir -p /backup

    local archive_name="vesta09823.2018-10-18"
    run wget --quiet --tries=3 --timeout=15 --read-timeout=15 --waitretry=3 --no-dns-cache "https://storage.khcontrolpanel.com/testing/data/${archive_name}.tar" -O "/backup/${archive_name}.tar"
    assert_success

    run v-restore-user $userbk "${archive_name}.tar"
    assert_success

    rm "/backup/${archive_name}.tar"
}

@test "Restore[2]: From Vesta [WEB]" {
    local domain="vesta09823.tld"
    validate_web_domain $userbk "${domain}" 'Hello Vesta'
}

@test "Restore[2]: From Vesta [DNS]" {
    local domain="vesta09823.tld"

    run v-list-dns-domain $userbk $domain
    assert_success

    run nslookup $domain 127.0.0.1
    assert_success
}

@test "Restore[2]: From Vesta [MAIL]" {
    local domain="vesta09823.tld"

    run v-list-mail-domain $userbk $domain
    assert_success
}

@test "Restore[2]: From Vesta [MAIL-Account]" {
    local domain="vesta09823.tld"

    run v-list-mail-account $userbk $domain testaccount
    assert_success
}

@test "Restore[2]: From Vesta [DB]" {
    run v-list-database $userbk "${userbk}_db"
    assert_success
}

@test "Restore[2]: From Vesta [CRON]" {
    run v-list-cron-job $userbk 1
    assert_success
}

@test "Restore[2]: From Vesta Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}

# Round trip of a fresh backup: web.conf keys that v-restore-user rebuilds
# one by one must survive the restore
@test "Restore[5]: KhControlPanel backup keeps SSL_KEY_ALGO of web domains" {
    local domain="ssl-key-algo.khcontrolpanel.com"

    if [ -d "$HOMEDIR/$userbk" ]; then
        run v-delete-user $userbk
        assert_success
        refute_output
    fi

    run v-add-user $userbk $userbk test@khcontrolpanel.com
    assert_success

    run v-add-web-domain $userbk $domain
    assert_success

    USER_DATA=$KHCP/data/users/$userbk
    add_object_key 'web' 'DOMAIN' "$domain" 'SSL_KEY_ALGO' 'LETSENCRYPT'
    update_object_value 'web' 'DOMAIN' "$domain" '$SSL_KEY_ALGO' 'ecdsa-384'
    assert_equal "$(get_object_value 'web' 'DOMAIN' "$domain" '$SSL_KEY_ALGO')" 'ecdsa-384'

    run v-backup-user $userbk
    assert_success

    local archive_name
    archive_name=$(grep -o "^BACKUP='[^']*'" "$USER_DATA/backup.conf" | tail -n1 | cut -d "'" -f 2)
    refute [ -z "$archive_name" ]
    assert_file_exist "$BACKUP/$archive_name"

    run v-delete-user $userbk
    assert_success
    refute_output

    run v-restore-user $userbk "$archive_name"
    assert_success

    rm -f "$BACKUP/$archive_name"

    assert_equal "$(get_object_value 'web' 'DOMAIN' "$domain" '$SSL_KEY_ALGO')" 'ecdsa-384'
}

@test "Restore[5]: KhControlPanel backup warns about mailboxes with an MD5 password" {
    local domain="md5-password.khcontrolpanel.com"
    local hash='$1$Ab3dEf9h$bzr9YWDGFWDVEJ4yFWGLK0'
    local account archive_name

    run v-add-mail-domain $userbk $domain
    assert_success
    for account in old crypt imported suspended bcrypt; do
        run v-add-mail-account $userbk $domain $account t3st-p4ssw0rd
        assert_success
    done

    USER_DATA=$KHCP/data/users/$userbk
    update_object_value "mail/$domain" 'ACCOUNT' 'old' '$MD5' "{MD5}$hash"
    update_object_value "mail/$domain" 'ACCOUNT' 'crypt' '$MD5' "{MD5-CRYPT}$hash"
    update_object_value "mail/$domain" 'ACCOUNT' 'imported' '$MD5' "{SHA512-CRYPT}$hash"
    update_object_value "mail/$domain" 'ACCOUNT' 'suspended' '$MD5' "{MD5}$hash"
    run v-suspend-mail-account $userbk $domain suspended
    assert_success

    source $KHCP/func/domain.sh
    run list_md5_mail_accounts $userbk $domain
    assert_output "old@$domain
crypt@$domain
imported@$domain
suspended@$domain"

    run v-backup-user $userbk
    assert_success
    archive_name=$(grep -o "^BACKUP='[^']*'" "$USER_DATA/backup.conf" | tail -n1 | cut -d "'" -f 2)

    run v-restore-mail-domain $userbk "$archive_name" $domain
    rm -f "$BACKUP/$archive_name"
    assert_success
    assert_line --partial "- old@$domain"
    assert_line --partial "- suspended@$domain"
    refute_line --partial "- bcrypt@$domain"
    refute_output --partial "$hash"
    # Only the administrator gets a notification
    run grep "Mailboxes with a weak password.*$domain" "$KHCP/data/users/$ROOT_USER/notifications.conf"
    assert_success
    run grep "Mailboxes with a weak password" "$USER_DATA/notifications.conf"
    assert_failure

    # A new password replaces the hash
    run v-change-mail-account-password $userbk $domain old n3w-p4ssw0rd
    assert_success
    run list_md5_mail_accounts $userbk $domain
    refute_line "old@$domain"
}

@test "Restore[5]: Cleanup" {
    run v-delete-user $userbk
    assert_success
    refute_output
}
