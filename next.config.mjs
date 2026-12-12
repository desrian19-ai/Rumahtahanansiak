/** @type {import('next').NextConfig} */
const nextConfig = {
  typescript: {
    ignoreBuildErrors: true,
  },
  eslint: {
    ignoreDuringBuilds: true,
  },
  images: {
    unoptimized: true,
    remotePatterns: [
      {
        protocol: 'https',
        hostname: '**.supabase.co',
      },
    ],
  },
  async redirects() {
    return [
      {
        source: '/gerai-rusi',
        destination: '/index.html#galeri',
        permanent: false,
      },
      {
        source: '/galeri',
        destination: '/index.html#galeri',
        permanent: false,
      },
    ];
  },
  async rewrites() {
    return [
      {
        source: '/admin',
        destination: '/admin.html',
      },
      {
        source: '/antrian',
        destination: '/antrian.html',
      },
      {
        source: '/berita',
        destination: '/berita.html',
      },
      {
        source: '/laporan-pegawai',
        destination: '/laporan-pegawai.html',
      },
    ];
  },
};

export default nextConfig;



