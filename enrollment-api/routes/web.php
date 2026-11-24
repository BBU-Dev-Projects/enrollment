<?php

use Illuminate\Support\Facades\Route;

Route::get('/', function () {
    return view('welcome');
});

Route::get('/payway/return', fn () => response()->view('payway-return'))->name('payway.return');
