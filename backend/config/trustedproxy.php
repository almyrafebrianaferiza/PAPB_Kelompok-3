<?php

return [

    /*
    | IP proxy (load balancer S1) yang header X-Forwarded-*-nya dipercaya,
    | dipisah koma. Kosong berarti tidak ada proxy yang dipercaya.
    */
    'proxies' => env('TRUSTED_PROXIES'),

];
