package com.autowifiadb.connects;
import android.content.*;
public class Boot extends BroadcastReceiver {
 static boolean enabled(Context c){return c.getSharedPreferences("cfg",0).getBoolean("auto",true);}
 public void onReceive(Context c,Intent i){if(enabled(c))c.startForegroundService(new Intent(c,Watch.class).setAction(i.getAction()));}
}
