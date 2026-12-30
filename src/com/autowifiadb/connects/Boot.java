package com.autowifiadb.connects;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

public class Boot extends BroadcastReceiver {
    @Override public void onReceive(Context context, Intent intent) {
        if (Watch.authorized(context)) {
            context.startForegroundService(new Intent(context, Watch.class)
                    .setAction(intent.getAction()));
        }
    }
}
