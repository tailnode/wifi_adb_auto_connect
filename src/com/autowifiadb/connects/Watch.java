package com.autowifiadb.connects;
import android.app.*;
import android.content.*;
import android.net.*;
import android.os.*;
import android.provider.Settings;
import android.util.Log;
public class Watch extends Service {
 static final String KEY="adb_wifi_enabled";
 static boolean authorized(Context context) {
  return context.checkSelfPermission("android.permission.WRITE_SECURE_SETTINGS")
      == android.content.pm.PackageManager.PERMISSION_GRANTED;
 }
 Handler h=new Handler(Looper.getMainLooper());
 ConnectivityManager cm;
 BroadcastReceiver wake=new BroadcastReceiver(){public void onReceive(Context c,Intent i){trigger(i.getAction());}};
 ConnectivityManager.NetworkCallback wifi=new ConnectivityManager.NetworkCallback(){
  public void onAvailable(Network n){trigger("WiFi");}
 };
 public void onCreate(){
  super.onCreate();
  NotificationManager nm=getSystemService(NotificationManager.class);
  nm.createNotificationChannel(new NotificationChannel("watch","自动恢复",NotificationManager.IMPORTANCE_LOW));
  startForeground(7,new Notification.Builder(this,"watch").setSmallIcon(getApplicationInfo().icon).setContentTitle("无线 ADB").setContentText("已启用开机和唤醒恢复").setContentIntent(PendingIntent.getActivity(this,0,new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, android.net.Uri.parse("package:"+getPackageName())),PendingIntent.FLAG_IMMUTABLE)).setOngoing(true).build());

  IntentFilter f=new IntentFilter(Intent.ACTION_SCREEN_ON);f.addAction(Intent.ACTION_USER_PRESENT);
  if(Build.VERSION.SDK_INT>=33)registerReceiver(wake,f,Context.RECEIVER_NOT_EXPORTED);else registerReceiver(wake,f);
  cm=getSystemService(ConnectivityManager.class);
  cm.registerNetworkCallback(new NetworkRequest.Builder().addTransportType(NetworkCapabilities.TRANSPORT_WIFI).build(),wifi,h);
 }
 public int onStartCommand(Intent i,int flags,int id){
  if(!authorized(this)){stopSelf();return START_NOT_STICKY;}
  trigger(i==null?"restart":i.getAction()==null?"installer":i.getAction());return START_STICKY;
 }
 void trigger(String event){
  Log.i("WifiAdbWatch","event="+event);
  h.removeCallbacks(check);h.post(check);
  for(int ms:new int[]{2500,8000,20000,45000})h.postDelayed(check,ms);
 }
 Runnable check=()->{
  if(!authorized(this)){stopSelf();return;}
  boolean online=false;
  for(Network n:cm.getAllNetworks()){NetworkCapabilities caps=cm.getNetworkCapabilities(n);if(caps!=null&&caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI))online=true;}
  if(!online)return;
  try{
   ContentResolver r=getContentResolver();
   int v=Settings.Global.getInt(r,KEY,0);
   if(v!=1)Settings.Global.putInt(r,KEY,1);
   Log.i("WifiAdbWatch","wifi_adb "+v+" -> "+Settings.Global.getInt(r,KEY,0));
  }catch(SecurityException e){Log.w("WifiAdbWatch","Missing WRITE_SECURE_SETTINGS");}
 };
 public IBinder onBind(Intent i){return null;}
 public void onDestroy(){cm.unregisterNetworkCallback(wifi);unregisterReceiver(wake);h.removeCallbacksAndMessages(null);super.onDestroy();}
}
