#pragma once
using PhoneKey = __UINTPTR_TYPE__;
struct PhoneContacts {
 PhoneKey id[10]={};
 int primary=-1;
 int find(PhoneKey key)const{if(key)for(int i=0;i<10;++i)if(id[i]==key)return i;return -1;}
 int begin(PhoneKey key){
  if(!key||find(key)>=0)return -1;
  for(int i=0;i<10;i++)if(!id[i]){id[i]=key;if(primary<0)primary=i;return i;}
  return -1;
 }
 void end(int n){if(n<0||n>=10)return;id[n]=0;if(primary==n)primary=-1;}
 static int scale(double p,double size,int pixels){
  if(size<=0||pixels<=0||p<=0)return 0;
  return p>=size?pixels-1:int(p*pixels/size);
 }
};
