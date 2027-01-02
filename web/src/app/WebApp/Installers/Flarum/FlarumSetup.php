<?php

declare(strict_types=1);

namespace KhControlPanel\WebApp\Installers\Flarum;

use KhControlPanel\System\Util;
use KhControlPanel\WebApp\BaseSetup;
use KhControlPanel\WebApp\InstallationTarget\InstallationTarget;

class FlarumSetup extends BaseSetup
{
    protected array $info = [
        'name' => 'Flarum',
        'group' => 'forum',
        'version' => 'latest',
        'thumbnail' => 'fl-thumb.png',
    ];

    protected array $config = [
        'form' => [
            'forum_title' => ['type' => 'text', 'value' => 'Flarum Forum'],
            'admin_username' => ['value' => 'fladmin', 'required' => true],
            'admin_email' => ['type' => 'email', 'required' => true],
            'admin_password' => ['type' => 'password', 'required' => true],
        ],
        'database' => true,
        'resources' => [
            'composer' => ['src' => 'flarum/flarum'],
        ],
        'server' => [
            'nginx' => [
                'template' => 'flarum-composer',
            ],
            'php' => [
                'supported' => ['8.3', '8.4', '8.5'],
            ],
        ],
    ];

    protected function setupApplication(InstallationTarget $target, array $options): void
    {
        $this->appcontext->createFile(
            $target->getDocRoot('.htaccess'),
            file_get_contents(__DIR__ . '/.htaccess'),
        );

        $this->appcontext->sendPostRequest($target->getUrl(), [
            'forumTitle' => $options['forum_title'],
            'dbDriver' => 'mysql',
            'dbHost' => $target->database->host,
            'dbName' => $target->database->name,
            'dbSchema' => '',
            'dbUsername' => $target->database->user,
            'dbPassword' => $target->database->password,
            'tablePrefix' => 'fl' . Util::generateString(5, false),
            'adminUsername' => $options['admin_username'],
            'adminEmail' => $options['admin_email'],
            'adminPassword' => $options['admin_password'],
            'adminPasswordConfirmation' => $options['admin_password'],
        ],
        [],
            $target->getResolveUrl()
        );
    }
}
