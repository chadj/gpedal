const path = require('path');

module.exports = {
  entry: './src/index.js',
  output: {
    filename: 'bundle.js',
    path: path.resolve(__dirname, 'dist')
  },
  devtool: 'eval-cheap-module-source-map',
  devServer: {
    static: path.join(__dirname, "dist"),
    compress: true,
    host: '0.0.0.0',
    port: 8443,
    server: 'https',
    hot: false,
  }
};
