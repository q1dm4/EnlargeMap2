/* SPDX-License-Identifier: GPL-2.0-only */
#ifndef MAP_WATER_PLAN_H
#define MAP_WATER_PLAN_H
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <vector>
#include <stdexcept>
namespace ExpansionWater {
// Cell kinds: land0, open sea-class1, river2, canal3, shore4, void5.
struct Profile {
 uint64_t valid=0,sea=0,lakes=0,rivers=0,canals=0,shore=0;
 uint32_t lake_bodies=0,sea_bodies=0,median_lake_area=0;
 std::vector<uint32_t> lake_areas;
 uint64_t Natural() const {return sea+lakes+rivers;}
};
inline Profile Assess(uint32_t w,uint32_t h,const std::vector<uint8_t> &cells){
 if(uint64_t(w)*h!=cells.size())throw std::runtime_error("Invalid water analysis dimensions");
 Profile p;std::vector<uint8_t> seen(cells.size());std::vector<uint32_t> queue,areas;
 for(uint32_t t=0;t<cells.size();++t){
  auto k=cells[t];if(k!=5)++p.valid;if(k==2)++p.rivers;if(k==3)++p.canals;if(k==4)++p.shore;
  if(k!=1||seen[t])continue;
  queue.clear();queue.push_back(t);seen[t]=1;bool edge=false;
  for(size_t i=0;i<queue.size();++i){uint32_t a=queue[i],x=a%w,y=a/w;edge|=x<=1||y<=1||x+2>=w||y+2>=h;
   auto add=[&](uint32_t n){if(!seen[n]&&cells[n]==1){seen[n]=1;queue.push_back(n);}};
   if(x)add(a-1);
   if(x+1<w)add(a+1);
   if(y)add(a-w);
   if(y+1<h)add(a+w);
  }
  if(edge){p.sea+=queue.size();++p.sea_bodies;}else{p.lakes+=queue.size();++p.lake_bodies;areas.push_back(queue.size());}
 }
 if(!areas.empty()){std::sort(areas.begin(),areas.end());p.median_lake_area=areas[areas.size()/2];p.lake_areas=areas;}
 return p;
}
struct Plan {std::vector<uint8_t> wet;uint64_t requested=0,sea_target=0,lake_target=0,wet_corners=0;};
inline Plan Generate(uint32_t w,uint32_t h,uint32_t ow,uint32_t oh,uint32_t ox,uint32_t oy,const Profile &p){
 Plan out;out.wet.resize(uint64_t(w)*h);
 auto safe=[&](int x,int y){return x>0&&y>0&&x<int(w)-1&&y<int(h)-1&&
  !(x>=int(ox)-17&&x<int(ox+ow)+17&&y>=int(oy)-17&&y<int(oy+oh)+17);};
 uint64_t added=0,available=0;std::vector<uint64_t> histogram(std::max(w,h));
 auto edge=[&](uint32_t x,uint32_t y){return std::min({x,y,w-1-x,h-1-y});};
 for(uint32_t y=1;y+1<h;++y)for(uint32_t x=1;x+1<w;++x){
  if(!(x>=ox&&x<ox+ow&&y>=oy&&y<oy+oh))++added;
  if(safe(x,y)){++available;++histogram[edge(x,y)];}
 }
 if(!p.valid||!p.Natural()||!available)return out;
 out.requested=std::min<uint64_t>(std::llround(double(p.Natural())/p.valid*added),available*9/10);
 // User-selected mixed mode retains a minority of each when only one exists.
 double share=(p.sea+p.lakes)?double(p.sea)/(p.sea+p.lakes):0.5;
 share=std::clamp(share,0.2,0.8);
 out.sea_target=std::llround(out.requested*share);out.lake_target=out.requested-out.sea_target;
 uint64_t total=0;uint32_t band=0;
 for(uint32_t d=1;d<histogram.size();++d){if(total+histogram[d]>out.sea_target)break;total+=histogram[d];band=d;}
 const uint32_t coast_amplitude=p.shore?band/3:0;
 auto coast_limit=[&](uint32_t x,uint32_t y){
  if(!coast_amplitude)return int(band);
  uint32_t d=edge(x,y),side=d==x?0:d==y?1:d==w-1-x?2:3;
  uint32_t along=(side==0||side==2)?y:x,segment=along/32,blend=along%32;
  auto hash=[&](uint32_t n){uint32_t v=(n+side*997+17)*2654435761U;v^=v>>16;return int(v%2001)-1000;};
  int noise=(hash(segment)*int(32-blend)+hash(segment+1)*int(blend))/32;
  return std::max(1,int(band)+noise*int(coast_amplitude)/1000);
 };
 for(uint32_t y=1;y+1<h;++y)for(uint32_t x=1;x+1<w;++x)if(band&&safe(x,y)&&int(edge(x,y))<=coast_limit(x,y)){out.wet[y*w+x]=1;++out.wet_corners;}
 uint32_t seed=0x57415452U^w^(h<<12)^uint32_t(p.Natural());
 auto random=[&](){seed=seed*1664525U+1013904223U;return seed;};
 uint64_t lakes=0;uint32_t base=std::clamp<uint32_t>(uint32_t(std::sqrt(double(p.median_lake_area?p.median_lake_area:1800)/3.141592653589793)),5,96);
 for(uint32_t attempt=0;attempt<50000&&lakes<out.lake_target;++attempt){
  uint32_t chosen=p.lake_areas.empty()?base:std::clamp<uint32_t>(uint32_t(std::ceil(std::sqrt(double(std::min<uint64_t>(p.lake_areas[random()%p.lake_areas.size()],std::max<uint64_t>(9,out.lake_target-lakes)))/3.141592653589793)))+1,3,96);
  int rx=std::max(3,int(chosen*(60+random()%81)/100)),ry=std::max(3,int(chosen*(60+random()%81)/100));
  if(attempt>5000){rx=std::min(rx,8);ry=std::min(ry,8);}
  int cx=1+random()%(w-2),cy=1+random()%(h-2);
  if(cx-rx<=int(band+coast_amplitude)+3||cy-ry<=int(band+coast_amplitude)+3||cx+rx>=int(w-band-coast_amplitude)-4||cy+ry>=int(h-band-coast_amplitude)-4)continue;
  if(!(cx+rx<int(ox)-18||cx-rx>=int(ox+ow)+18||cy+ry<int(oy)-18||cy-ry>=int(oy+oh)+18))continue;
  for(int y=cy-ry;y<=cy+ry;++y)for(int x=cx-rx;x<=cx+rx;++x){
   double dx=double(x-cx)/rx,dy=double(y-cy)/ry;
   if(dx*dx+dy*dy>1.0||!safe(x,y))continue;
   auto &k=out.wet[y*w+x];if(k==0){k=2;++out.wet_corners;
    for(int yy=y-1;yy<=y;++yy)for(int xx=x-1;xx<=x;++xx){
     auto i=uint32_t(yy)*w+xx;
     if(out.wet[i]==2&&out.wet[i+1]&&out.wet[i+w]&&out.wet[i+w+1])++lakes;
    }
   }
  }
 }
 return out;
}
}
#endif
