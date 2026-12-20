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
    | Aminmart Sidecar Index Directory
    |--------------------------------------------------------------------------
    |
    | Generated transaction indexes are stored outside the original POS
    | database directory. This directory must be writable by the connector.
    |
    */

    'index_path' => env(
        'AMINMART_INDEX_PATH',
        storage_path('app/aminmart/indexes')
    ),

    /*
    |--------------------------------------------------------------------------
    | Allowed MyISAM Tables
    |--------------------------------------------------------------------------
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
