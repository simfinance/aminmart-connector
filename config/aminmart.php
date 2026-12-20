<?php

return [

    /*
    |--------------------------------------------------------------------------
    | Aminmart POS Database Directory
    |--------------------------------------------------------------------------
    |
    | Absolute path to the directory containing the original MyISAM table
    | files. The connector only reads files from this directory.
    |
    */

    'database_path' => env(
        'AMINMART_DATABASE_PATH',
        storage_path('app/aminmart/database')
    ),

    /*
    |--------------------------------------------------------------------------
    | Allowed MyISAM Tables
    |--------------------------------------------------------------------------
    |
    | Only tables listed here can be inspected by the file reader.
    | Keep this list narrow and add tables only when they are required.
    |
    */

    'tables' => [
        'djual',
    ],

    /*
    |--------------------------------------------------------------------------
    | MyISAM File Extensions
    |--------------------------------------------------------------------------
    */

    'extensions' => [
        'definition' => '.frm',
        'data' => '.MYD',
        'index' => '.MYI',
    ],

];
